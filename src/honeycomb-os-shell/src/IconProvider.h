#pragma once
#include <QQuickImageProvider>
#include <QIcon>
#include <QFile>
#include <QPixmap>
#include <QStringList>

class IconProvider : public QQuickImageProvider {
public:
    IconProvider() : QQuickImageProvider(QQuickImageProvider::Pixmap) {}

    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requestedSize) override {
        const QSize target = requestedSize.isValid() ? requestedSize : QSize(64, 64);
        QIcon icon;

        if (id.startsWith('/')) {
            if (QFile::exists(id)) icon = QIcon(id);
        } else {
            const QString raw = id.trimmed();
            const QString lower = raw.toLower();
            QStringList candidates;
            candidates << raw << lower;

            // Strip reverse-DNS prefixes (e.g. org.kde.dolphin -> dolphin)
            if (lower.contains('.')) {
                const QString tail = lower.section('.', -1);
                if (!tail.isEmpty()) candidates << tail;
            }
            // Common WM_CLASS / app aliases
            if (lower.contains("firefox")) candidates << "firefox-esr" << "firefox";
            else if (lower.contains("dolphin")) candidates << "system-file-manager" << "org.kde.dolphin";
            else if (lower.contains("kitty")) candidates << "kitty" << "utilities-terminal";
            else if (lower.contains("konsole") || lower.contains("terminal")) candidates << "utilities-terminal";
            else if (lower.contains("settings") || lower.contains("systemsettings")) candidates << "preferences-system";
            else if (lower.contains("flatpak") || lower.contains("gentom-flatpak")) candidates << "system-software-install";
            else if (lower.contains("taskmanager") || lower.contains("htop")) candidates << "utilities-system-monitor";
            else if (lower.contains("gentom") || lower.contains("yad") || lower.contains("installer")) candidates << "gentomos" << "system-software-install";

            for (const QString &name : candidates) {
                icon = QIcon::fromTheme(name);
                if (!icon.isNull()) break;
                const QString png = QStringLiteral("/usr/share/pixmaps/%1.png").arg(name);
                const QString svg = QStringLiteral("/usr/share/pixmaps/%1.svg").arg(name);
                if (QFile::exists(png)) { icon = QIcon(png); break; }
                if (QFile::exists(svg)) { icon = QIcon(svg); break; }
            }
        }
        if (icon.isNull()) icon = QIcon::fromTheme(QStringLiteral("applications-other"));
        if (icon.isNull()) icon = QIcon::fromTheme(QStringLiteral("application-x-executable"));

        QPixmap px = icon.pixmap(target);
        if (px.isNull()) {
            px = QPixmap(target);
            px.fill(Qt::transparent);
        }
        if (size) *size = px.size();
        return px;
    }
};
