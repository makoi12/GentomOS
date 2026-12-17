#include "AppModel.h"
#include <QDirIterator>
#include <QLocale>
#include <QFile>
#include <QFileInfo>
#include <QTextStream>
#include <QStandardPaths>
#include <QProcess>
#include <QRegularExpression>
#include <QSet>
#include <algorithm>

AppModel::AppModel(QObject *parent) : QAbstractListModel(parent) { reload(); }

int AppModel::rowCount(const QModelIndex &parent) const {
    return parent.isValid() ? 0 : m_filteredApps.size();
}

QVariant AppModel::data(const QModelIndex &index, int role) const {
    if (!index.isValid() || index.row() >= m_filteredApps.size()) return {};
    const auto &app = m_filteredApps.at(index.row());
    switch (role) {
    case IdRole: return app.id;
    case NameRole: return app.name;
    case IconRole: return app.icon;
    case ExecRole: return app.exec;
    case CategoryRole: return app.categoryGroup;
    case TerminalRole: return app.terminal;
    default: return {};
    }
}

QHash<int, QByteArray> AppModel::roleNames() const {
    return {
        {IdRole, "appId"}, {NameRole, "appName"}, {IconRole, "appIcon"},
        {ExecRole, "appExec"}, {CategoryRole, "appCategory"}, {TerminalRole, "appTerminal"}
    };
}

void AppModel::setFilter(const QString &f) {
    if (m_filter == f) return;
    m_filter = f;
    emit filterChanged();
    applyFilter();
}

void AppModel::setCategory(const QString &c) {
    if (m_category == c) return;
    m_category = c;
    emit categoryChanged();
    applyFilter();
}

QString AppModel::mapCategory(const QString &rawCats) {
    if (rawCats.contains("Network") || rawCats.contains("WebBrowser")) return QStringLiteral("Internet");
    if (rawCats.contains("Development") || rawCats.contains("IDE")) return QStringLiteral("Dev");
    if (rawCats.contains("AudioVideo") || rawCats.contains("Graphics")) return QStringLiteral("Media");
    if (rawCats.contains("System") || rawCats.contains("Settings")) return QStringLiteral("System");
    return QStringLiteral("Apps");
}

void AppModel::reload() {
    m_allApps.clear();
    QSet<QString> seen;
    const QStringList paths = QStandardPaths::standardLocations(QStandardPaths::ApplicationsLocation);

    for (const QString &dirPath : paths) {
        QDirIterator it(dirPath, {"*.desktop"}, QDir::Files,
                        QDirIterator::Subdirectories | QDirIterator::FollowSymlinks);
        while (it.hasNext()) {
            const QString filePath = it.next();
            const QString fileName = QFileInfo(filePath).fileName();
            if (seen.contains(fileName)) continue;

            QFile f(filePath);
            if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) continue;

            QTextStream in(&f);
            bool inEntry = false, noDisplay = false, isApp = false;
            QString rawCats, nameAr;
            DesktopApp app;
            app.id = fileName;

            while (!in.atEnd()) {
                const QString line = in.readLine().trimmed();
                if (line.isEmpty() || line.startsWith('#')) continue;
                if (line.startsWith('[')) { inEntry = (line == QLatin1String("[Desktop Entry]")); continue; }
                if (!inEntry) continue;

                const int eq = line.indexOf('=');
                if (eq <= 0) continue;
                const QString key = line.left(eq).trimmed();
                const QString val = line.mid(eq + 1).trimmed();

                if (key == QLatin1String("Type") && val == QLatin1String("Application")) isApp = true;
                else if ((key == QLatin1String("NoDisplay") || key == QLatin1String("Hidden")) && val == QLatin1String("true")) noDisplay = true;
                else if (key == QLatin1String("Name[ar]")) nameAr = val;
                else if (key == QLatin1String("Name") && app.name.isEmpty()) app.name = val;
                else if (key == QLatin1String("Exec")) app.exec = val;
                else if (key == QLatin1String("Icon")) app.icon = val;
                else if (key == QLatin1String("Categories")) rawCats = val;
                else if (key == QLatin1String("Terminal") && val == QLatin1String("true")) app.terminal = true;
            }

            if (!nameAr.isEmpty() && QLocale::system().language() == QLocale::Arabic) app.name = nameAr;
            app.categoryGroup = mapCategory(rawCats);

            if (isApp && !noDisplay && !app.name.isEmpty() && !app.exec.isEmpty()) {
                seen.insert(fileName);
                m_allApps.append(app);
            }
        }
    }

    std::sort(m_allApps.begin(), m_allApps.end(), [](const DesktopApp &a, const DesktopApp &b) {
        return a.name.compare(b.name, Qt::CaseInsensitive) < 0;
    });
    applyFilter();
}

void AppModel::applyFilter() {
    beginResetModel();
    m_filteredApps.clear();
    for (const auto &app : m_allApps) {
        const bool catMatch = (m_category == QLatin1String("All") || app.categoryGroup == m_category);
        const bool txtMatch = (m_filter.isEmpty() || app.name.contains(m_filter, Qt::CaseInsensitive) ||
                               app.id.contains(m_filter, Qt::CaseInsensitive));
        if (catMatch && txtMatch) m_filteredApps.append(app);
    }
    endResetModel();
    emit countChanged();
}

void AppModel::launch(const QString &execCmd, bool terminal) {
    QString cleaned = execCmd;
    cleaned.remove(QRegularExpression(QStringLiteral("%[fFuUdDnNickvm]")));
    cleaned = cleaned.trimmed();
    if (cleaned.isEmpty()) return;

    if (terminal) {
        QProcess::startDetached(QStringLiteral("/bin/sh"), {QStringLiteral("-c"),
            QStringLiteral("kitty -e %1 || konsole -e %1 || x-terminal-emulator -e %1").arg(cleaned)});
    } else {
        QProcess::startDetached(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), cleaned});
    }
}

void AppModel::launchFirst() {
    if (!m_filteredApps.isEmpty()) {
        const auto &app = m_filteredApps.first();
        launch(app.exec, app.terminal);
    }
}
