#include "WindowModel.h"
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QStandardPaths>
#include <QFile>
#include <QTextStream>
#include <QRegularExpression>
#include <QStringList>

WindowModel::WindowModel(QObject *parent) : QAbstractListModel(parent) {
    auto bus = QDBusConnection::sessionBus();
    bus.registerService(QStringLiteral("org.honeycomb.Shell"));
    bus.registerObject(QStringLiteral("/WindowManager"), this, QDBusConnection::ExportAllSlots);
}

int WindowModel::rowCount(const QModelIndex &parent) const {
    return parent.isValid() ? 0 : m_windows.size();
}

QVariant WindowModel::data(const QModelIndex &index, int role) const {
    if (!index.isValid() || index.row() >= m_windows.size()) return {};
    const auto &w = m_windows.at(index.row());
    switch (role) {
    case IdRole: return w.id;
    case TitleRole: return w.title;
    case AppClassRole: return w.appClass;
    case MinimizedRole: return w.minimized;
    case ActiveRole: return w.active;
    default: return {};
    }
}

QHash<int, QByteArray> WindowModel::roleNames() const {
    return {
        {IdRole, "winId"}, {TitleRole, "winTitle"}, {AppClassRole, "winClass"},
        {MinimizedRole, "winMinimized"}, {ActiveRole, "winActive"}
    };
}

void WindowModel::onWindowAdded(const QString &id, const QString &title, const QString &appClass, bool minimized) {
    const QString cls = appClass.trimmed().toLower();
    const QString ttl = title.trimmed();
    if (cls.isEmpty() && ttl.isEmpty()) return;
    const QStringList ignored = {
        QStringLiteral("honeycomb"), QStringLiteral("plasmashell"), QStringLiteral("kwin"),
        QStringLiteral("ksmserver"), QStringLiteral("kscreenlocker"), QStringLiteral("polkit"),
        QStringLiteral("xwaylandvideobridge"), QStringLiteral("kded"), QStringLiteral("krunner"),
        QStringLiteral("org.honeycomb")
    };
    for (const QString &bad : ignored) {
        if (cls.contains(bad)) return;
    }
    for (const auto &w : m_windows) if (w.id == id) return;
    beginInsertRows(QModelIndex(), m_windows.size(), m_windows.size());
    m_windows.append({id, title, appClass.toLower(), minimized, false});
    endInsertRows();
    emit countChanged();
}

void WindowModel::onWindowRemoved(const QString &id) {
    for (int i = 0; i < m_windows.size(); ++i) {
        if (m_windows[i].id == id) {
            beginRemoveRows(QModelIndex(), i, i);
            m_windows.removeAt(i);
            endRemoveRows();
            emit countChanged();
            break;
        }
    }
    if (m_activeId == id) {
        m_activeId.clear();
        m_activeTitle = QStringLiteral("Honeycomb DE");
        emit activeWindowChanged();
    }
}

void WindowModel::onWindowActivated(const QString &id) {
    m_activeId = id;
    bool found = false;
    for (int i = 0; i < m_windows.size(); ++i) {
        const bool isAct = (m_windows[i].id == id);
        if (m_windows[i].active != isAct) {
            m_windows[i].active = isAct;
            emit dataChanged(index(i), index(i), {ActiveRole});
        }
        if (isAct) {
            found = true;
            m_activeTitle = m_windows[i].title.isEmpty() ? m_windows[i].appClass : m_windows[i].title;
        }
    }
    if (!found) m_activeTitle = QStringLiteral("Honeycomb DE");
    emit activeWindowChanged();
}

void WindowModel::onWindowUpdated(const QString &id, const QString &title, bool minimized) {
    for (int i = 0; i < m_windows.size(); ++i) {
        if (m_windows[i].id == id) {
            m_windows[i].title = title;
            m_windows[i].minimized = minimized;
            emit dataChanged(index(i), index(i), {TitleRole, MinimizedRole});
            if (m_windows[i].active) {
                m_activeTitle = title;
                emit activeWindowChanged();
            }
            break;
        }
    }
}

void WindowModel::runKWinAction(const QString &id, const QString &jsBody) {
    if (id.isEmpty()) return;
    QString safeId = id;
    safeId.remove(QRegularExpression(QStringLiteral("[^a-zA-Z0-9_{}-]")));

    const QString scriptPath = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation)
                               + QStringLiteral("/honeycomb-winact.js");
    QFile f(scriptPath);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Text | QIODevice::Truncate)) return;
    QTextStream out(&f);
    out << "var list = workspace.windowList();\n"
        << "for (var i = 0; i < list.length; i++) {\n"
        << "  var w = list[i];\n"
        << "  if (w.internalId.toString() === '" << safeId << "') {\n"
        << "    " << jsBody << "\n"
        << "    break;\n"
        << "  }\n"
        << "}\n";
    f.close();

    QDBusInterface scripting(QStringLiteral("org.kde.KWin"), QStringLiteral("/Scripting"),
                             QStringLiteral("org.kde.kwin.Scripting"));
    scripting.call(QStringLiteral("unloadScript"), QStringLiteral("hc_act"));
    QDBusReply<int> reply = scripting.call(QStringLiteral("loadScript"), scriptPath, QStringLiteral("hc_act"));
    if (reply.isValid() && reply.value() >= 0) {
        QDBusInterface script(QStringLiteral("org.kde.KWin"),
                              QStringLiteral("/Scripting/Script%1").arg(reply.value()),
                              QStringLiteral("org.kde.kwin.Script"));
        script.call(QStringLiteral("run"));
    }
}

void WindowModel::toggleWindow(const QString &id) {
    runKWinAction(id, QStringLiteral("if (w.minimized) { w.minimized = false; workspace.activeWindow = w; } else if (workspace.activeWindow === w) { w.minimized = true; } else { workspace.activeWindow = w; }"));
}
void WindowModel::minimizeWindow(const QString &id) { runKWinAction(id, QStringLiteral("w.minimized = true;")); }
void WindowModel::maximizeWindow(const QString &id) { runKWinAction(id, QStringLiteral("w.setMaximize(w.maximizeMode === 0, w.maximizeMode === 0);")); }
void WindowModel::closeWindow(const QString &id) { runKWinAction(id, QStringLiteral("w.closeWindow();")); }
