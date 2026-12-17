#include "SystemBackend.h"
#include <QProcess>
#include <QFile>
#include <QDir>
#include <QImage>
#include <QColor>
#include <QtMath>
#include <QDirIterator>
#include <QTextStream>
#include <QCoreApplication>
#include <QRegularExpression>
#include <QStandardPaths>

SystemBackend::SystemBackend(QObject *parent)
    : QObject(parent), m_settings(QStringLiteral("HoneycombDE"), QStringLiteral("Shell")) {

    m_showGrid = m_settings.value(QStringLiteral("showGrid"), false).toBool();
    m_glassOpacity = m_settings.value(QStringLiteral("glassOpacity"), 0.62).toDouble();
    m_darkMode = m_settings.value(QStringLiteral("darkMode"), true).toBool();
    m_accentColor = m_settings.value(QStringLiteral("accentColor"), QStringLiteral("#5AC8FA")).toString();
    m_wallpaperPath = m_settings.value(QStringLiteral("wallpaperPath"), QString()).toString();
    m_dockIconSize = m_settings.value(QStringLiteral("dockIconSize"), 44).toInt();

    QDir blDir(QStringLiteral("/sys/class/backlight"));
    const auto blList = blDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    if (!blList.isEmpty()) m_backlightPath = blDir.filePath(blList.first());

    scanWallpapers();
    connect(&m_timer, &QTimer::timeout, this, [this]() {
        pollFastStats();
        pollAsyncProcesses();
    });
    m_timer.start(2500);
    pollFastStats();
    pollAsyncProcesses();
}

void SystemBackend::scanWallpapers() {
    m_wallpapers.clear();
    const QStringList dirs = {
        QStandardPaths::writableLocation(QStandardPaths::PicturesLocation),
        QStringLiteral("/usr/share/wallpapers")
    };
    for (const QString &d : dirs) {
        if (!QDir(d).exists()) continue;
        QDirIterator it(d, {"*.jpg", "*.jpeg", "*.png", "*.webp"}, QDir::Files, QDirIterator::Subdirectories);
        while (it.hasNext() && m_wallpapers.size() < 24) m_wallpapers.append(it.next());
    }
}

void SystemBackend::pollFastStats() {
    QFile statFile(QStringLiteral("/proc/stat"));
    if (statFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QStringList parts = QString::fromUtf8(statFile.readLine()).split(QRegularExpression("\\s+"), Qt::SkipEmptyParts);
        if (parts.size() >= 5 && parts[0] == QLatin1String("cpu")) {
            qint64 idle = parts[4].toLongLong(), total = 0;
            for (int i = 1; i < parts.size(); ++i) total += parts[i].toLongLong();
            if (m_prevTotal > 0 && total > m_prevTotal) {
                m_cpuPercent = static_cast<int>((((total - m_prevTotal) - (idle - m_prevIdle)) * 100) / (total - m_prevTotal));
            }
            m_prevIdle = idle; m_prevTotal = total;
        }
    }

    QFile memFile(QStringLiteral("/proc/meminfo"));
    if (memFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        long total = 0, avail = 0;
        QTextStream in(&memFile);
        while (!in.atEnd()) {
            const QString line = in.readLine();
            if (line.startsWith(QLatin1String("MemTotal:"))) total = line.split(QRegularExpression("\\s+")).value(1).toLong();
            else if (line.startsWith(QLatin1String("MemAvailable:"))) avail = line.split(QRegularExpression("\\s+")).value(1).toLong();
        }
        if (total > 0) m_memPercent = static_cast<int>(((total - avail) * 100) / total);
    }

    QDir psDir(QStringLiteral("/sys/class/power_supply"));
    const QStringList bats = psDir.entryList({QStringLiteral("BAT*")}, QDir::Dirs);
    m_hasBattery = !bats.isEmpty();
    if (m_hasBattery) {
        const QString &entry = bats.first();
        QFile cap(psDir.filePath(entry + QStringLiteral("/capacity")));
        if (cap.open(QIODevice::ReadOnly)) m_battery = cap.readAll().trimmed().toInt();
        QFile st(psDir.filePath(entry + QStringLiteral("/status")));
        if (st.open(QIODevice::ReadOnly)) m_charging = (st.readAll().trimmed() == QLatin1String("Charging"));
    } else {
        m_battery = 0;
        m_charging = false;
    }

    if (!m_backlightPath.isEmpty()) {
        QFile cur(m_backlightPath + "/brightness"), maxF(m_backlightPath + "/max_brightness");
        if (cur.open(QIODevice::ReadOnly) && maxF.open(QIODevice::ReadOnly)) {
            const int c = cur.readAll().trimmed().toInt(), m = maxF.readAll().trimmed().toInt();
            if (m > 0) m_brightness = (c * 100) / m;
        }
    }
    emit statsChanged();
}

void SystemBackend::pollAsyncProcesses() {
    if (!m_pollingVol) {
        m_pollingVol = true;
        auto *p = new QProcess(this);
        connect(p, &QProcess::finished, this, [this, p]() {
            const QString out = QString::fromUtf8(p->readAllStandardOutput());
            const auto m = QRegularExpression(QStringLiteral("Volume:\\s*([0-9.]+)")).match(out);
            if (m.hasMatch()) m_volume = static_cast<int>(m.captured(1).toDouble() * 100.0);
            m_muted = out.contains(QLatin1String("[MUTED]"));
            m_pollingVol = false; emit statsChanged(); p->deleteLater();
        });
        p->start(QStringLiteral("wpctl"), {QStringLiteral("get-volume"), QStringLiteral("@DEFAULT_AUDIO_SINK@")});
    }

    if (!m_pollingNet) {
        m_pollingNet = true;
        auto *p = new QProcess(this);
        connect(p, &QProcess::finished, this, [this, p]() {
            const QString out = QString::fromUtf8(p->readAllStandardOutput()).trimmed();
            m_networkName = out.isEmpty() ? QStringLiteral("Offline") : out.split('\n').first().section(':', 0, 0);
            m_pollingNet = false; emit statsChanged(); p->deleteLater();
        });
        p->start(QStringLiteral("nmcli"), {QStringLiteral("-t"), QStringLiteral("-f"), QStringLiteral("NAME,TYPE"),
                                           QStringLiteral("connection"), QStringLiteral("show"), QStringLiteral("--active")});

        auto *w = new QProcess(this);
        connect(w, &QProcess::finished, this, [this, w]() {
            m_wifiEnabled = (QString::fromUtf8(w->readAllStandardOutput()).trimmed() == QLatin1String("enabled"));
            emit statsChanged(); w->deleteLater();
        });
        w->start(QStringLiteral("nmcli"), {QStringLiteral("radio"), QStringLiteral("wifi")});
    }

    if (!m_pollingBt) {
        m_pollingBt = true;
        auto *p = new QProcess(this);
        connect(p, &QProcess::finished, this, [this, p]() {
            m_bluetoothEnabled = QString::fromUtf8(p->readAllStandardOutput()).contains(QLatin1String("Powered: yes"));
            m_pollingBt = false; emit statsChanged(); p->deleteLater();
        });
        p->start(QStringLiteral("bluetoothctl"), {QStringLiteral("show")});
    }

    if (!m_pollingKbd) {
        m_pollingKbd = true;
        auto *p = new QProcess(this);
        connect(p, &QProcess::finished, this, [this, p]() {
            const QString out = QString::fromUtf8(p->readAllStandardOutput());
            const auto m = QRegularExpression(QStringLiteral("layout:\\s*([A-Za-z0-9_-]+)")).match(out);
            if (m.hasMatch()) {
                const QString lay = m.captured(1).toLower();
                m_keyboardLayout = lay.startsWith(QLatin1String("ar")) ? QStringLiteral("AR") : QStringLiteral("EN");
            }
            m_pollingKbd = false; emit statsChanged(); p->deleteLater();
        });
        p->start(QStringLiteral("setxkbmap"), {QStringLiteral("-query")});
    }
}

void SystemBackend::setShowHoneycombGrid(bool v) { m_showGrid = v; m_settings.setValue("showGrid", v); emit appearanceChanged(); }
void SystemBackend::setGlassOpacity(double v) { m_glassOpacity = v; m_settings.setValue("glassOpacity", v); emit appearanceChanged(); }
void SystemBackend::setDarkMode(bool v) { m_darkMode = v; m_settings.setValue("darkMode", v); QProcess::startDetached(QStringLiteral("/usr/local/bin/gentom-theme-sync"), {v ? QStringLiteral("dark") : QStringLiteral("light")}); emit appearanceChanged(); }
void SystemBackend::setAccentColor(const QString &c) { m_accentColor = c; m_settings.setValue("accentColor", c); QProcess::startDetached(QStringLiteral("/usr/local/bin/gentom-accent-sync"), {c}); emit appearanceChanged(); }
static QString extractDominantAccent(const QString &path) {
    QImage img(path);
    if (img.isNull()) return QString();
    img = img.scaled(48, 48, Qt::KeepAspectRatio, Qt::FastTransformation).convertToFormat(QImage::Format_RGB32);
    double sumX = 0.0, sumY = 0.0, weightSum = 0.0;
    double satSum = 0.0;
    for (int y = 0; y < img.height(); ++y) {
        for (int x = 0; x < img.width(); ++x) {
            const QColor c = img.pixelColor(x, y);
            float h, s, v;
            c.getHsvF(&h, &s, &v);
            if (h < 0.0f || v < 0.18f || v > 0.96f || s < 0.22f) continue;
            const double w = double(s) * double(v);
            const double rad = double(h) * 2.0 * 3.14159265358979323846;
            sumX += qCos(rad) * w;
            sumY += qSin(rad) * w;
            satSum += double(s) * w;
            weightSum += w;
        }
    }
    if (weightSum <= 0.001) return QStringLiteral("#5AC8FA");
    double avgHue = qAtan2(sumY, sumX) / (2.0 * 3.14159265358979323846);
    if (avgHue < 0.0) avgHue += 1.0;
    const double avgSat = qBound(0.45, satSum / weightSum, 0.85);
    return QColor::fromHsvF(float(avgHue), float(avgSat), 0.96f).name(QColor::HexRgb);
}

void SystemBackend::setWallpaperPath(const QString &p) {
    m_wallpaperPath = p;
    m_settings.setValue("wallpaperPath", p);
    const QString adapted = extractDominantAccent(p);
    if (!adapted.isEmpty()) {
        m_accentColor = adapted;
        m_settings.setValue("accentColor", adapted);
        QProcess::startDetached(QStringLiteral("/usr/local/bin/gentom-accent-sync"), {adapted});
    }
    emit appearanceChanged();
}
void SystemBackend::setDockIconSize(int s) { m_dockIconSize = qBound(32, s, 56); m_settings.setValue("dockIconSize", m_dockIconSize); emit appearanceChanged(); }

void SystemBackend::setVolume(int percent) {
    m_volume = qBound(0, percent, 100);
    QProcess::startDetached(QStringLiteral("wpctl"), {QStringLiteral("set-volume"), QStringLiteral("@DEFAULT_AUDIO_SINK@"), QString::number(m_volume) + "%"});
    emit statsChanged();
}
void SystemBackend::toggleMute() {
    m_muted = !m_muted;
    QProcess::startDetached(QStringLiteral("wpctl"), {QStringLiteral("set-mute"), QStringLiteral("@DEFAULT_AUDIO_SINK@"), QStringLiteral("toggle")});
    emit statsChanged();
}
void SystemBackend::setBrightness(int percent) {
    m_brightness = qBound(5, percent, 100);
    QProcess::startDetached(QStringLiteral("brightnessctl"), {QStringLiteral("set"), QString::number(m_brightness) + "%"});
    emit statsChanged();
}
void SystemBackend::toggleWifi() {
    m_wifiEnabled = !m_wifiEnabled;
    QProcess::startDetached(QStringLiteral("nmcli"), {QStringLiteral("radio"), QStringLiteral("wifi"), m_wifiEnabled ? QStringLiteral("on") : QStringLiteral("off")});
    emit statsChanged();
}
void SystemBackend::toggleBluetooth() {
    m_bluetoothEnabled = !m_bluetoothEnabled;
    QProcess::startDetached(QStringLiteral("bluetoothctl"), {QStringLiteral("power"), m_bluetoothEnabled ? QStringLiteral("on") : QStringLiteral("off")});
    emit statsChanged();
}
void SystemBackend::toggleKeyboardLayout() {
    const bool toArabic = (m_keyboardLayout != QLatin1String("AR"));
    m_keyboardLayout = toArabic ? QStringLiteral("AR") : QStringLiteral("EN");
    const QString target = toArabic ? QStringLiteral("ar") : QStringLiteral("us");
    QProcess::startDetached(QStringLiteral("/bin/sh"), {
        QStringLiteral("-c"),
        QStringLiteral("setxkbmap %1 2>/dev/null || qdbus6 org.kde.keyboard /Layouts setLayout %2 2>/dev/null || true")
            .arg(target, toArabic ? QStringLiteral("1") : QStringLiteral("0"))
    });
    emit statsChanged();
}
void SystemBackend::openNetworkSettings() {
    QProcess::startDetached(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), QStringLiteral("nm-connection-editor || konsole -e nmtui")});
}
void SystemBackend::lockScreen() { QProcess::startDetached(QStringLiteral("/usr/local/bin/gentom-lock-screen"), {}); }
void SystemBackend::logout() {
    QProcess::startDetached(QStringLiteral("/bin/sh"), {
        QStringLiteral("-c"),
        QStringLiteral("qdbus6 org.kde.Shutdown /Shutdown logout 2>/dev/null || qdbus org.kde.ksmserver /KSMServer logout 0 0 0 2>/dev/null || loginctl terminate-session \"$XDG_SESSION_ID\" 2>/dev/null || true")
    });
    QCoreApplication::quit();
}
void SystemBackend::reboot() { QProcess::startDetached(QStringLiteral("systemctl"), {QStringLiteral("reboot")}); }
void SystemBackend::poweroff() { QProcess::startDetached(QStringLiteral("systemctl"), {QStringLiteral("poweroff")}); }
