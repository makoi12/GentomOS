#include "NotificationDaemon.h"
#include <QDBusConnection>
#include <QTimer>
#include <QTime>

NotificationDaemon::NotificationDaemon(QObject *parent)
    : QAbstractListModel(parent), m_settings(QStringLiteral("HoneycombDE"), QStringLiteral("Shell")) {
    m_dnd = m_settings.value(QStringLiteral("doNotDisturb"), false).toBool();

    auto bus = QDBusConnection::sessionBus();
    bus.registerService(QStringLiteral("org.freedesktop.Notifications"));
    bus.registerObject(QStringLiteral("/org/freedesktop/Notifications"), this,
                       QDBusConnection::ExportAllSlots | QDBusConnection::ExportAllSignals);
}

int NotificationDaemon::rowCount(const QModelIndex &parent) const {
    return parent.isValid() ? 0 : m_items.size();
}

QVariant NotificationDaemon::data(const QModelIndex &index, int role) const {
    if (!index.isValid() || index.row() >= m_items.size()) return {};
    const auto &n = m_items.at(index.row());
    switch (role) {
    case IdRole: return n.id;
    case AppNameRole: return n.appName;
    case IconRole: return n.appIcon;
    case SummaryRole: return n.summary;
    case BodyRole: return n.body;
    case TimeRole: return n.timestamp;
    case ToastVisibleRole: return n.toastVisible;
    default: return {};
    }
}

QHash<int, QByteArray> NotificationDaemon::roleNames() const {
    return {
        {IdRole, "notifId"}, {AppNameRole, "notifApp"}, {IconRole, "notifIcon"},
        {SummaryRole, "notifSummary"}, {BodyRole, "notifBody"},
        {TimeRole, "notifTime"}, {ToastVisibleRole, "toastVisible"}
    };
}

int NotificationDaemon::activeToastCount() const {
    int c = 0;
    for (const auto &n : m_items) if (n.toastVisible) ++c;
    return c;
}

void NotificationDaemon::setDoNotDisturb(bool v) {
    if (m_dnd == v) return;
    m_dnd = v;
    m_settings.setValue(QStringLiteral("doNotDisturb"), v);
    emit doNotDisturbChanged();
}

uint NotificationDaemon::Notify(const QString &appName, uint replacesId, const QString &appIcon,
                                const QString &summary, const QString &body, const QStringList &,
                                const QVariantMap &, int expireTimeout) {
    const uint id = (replacesId > 0) ? replacesId : m_nextId++;
    const QString now = QTime::currentTime().toString(QStringLiteral("hh:mm"));
    const QString icon = appIcon.isEmpty() ? QStringLiteral("dialog-information") : appIcon;
    const bool showToast = !m_dnd;

    for (int i = 0; i < m_items.size(); ++i) {
        if (m_items[i].id == id) {
            m_items[i] = {id, appName, icon, summary, body, now, showToast};
            emit dataChanged(index(i), index(i));
            emit activeToastCountChanged();
            return id;
        }
    }

    beginInsertRows(QModelIndex(), 0, 0);
    m_items.prepend({id, appName, icon, summary, body, now, showToast});
    endInsertRows();
    emit totalCountChanged();
    emit activeToastCountChanged();

    const int timeoutMs = (expireTimeout > 0) ? qBound(2000, expireTimeout, 12000) : 5000;
    QTimer::singleShot(timeoutMs, this, [this, id]() { dismissToast(id); });
    return id;
}

void NotificationDaemon::dismissToast(uint id) {
    for (int i = 0; i < m_items.size(); ++i) {
        if (m_items[i].id == id && m_items[i].toastVisible) {
            m_items[i].toastVisible = false;
            emit dataChanged(index(i), index(i), {ToastVisibleRole});
            emit activeToastCountChanged();
            break;
        }
    }
}

void NotificationDaemon::removeNotification(uint id) {
    for (int i = 0; i < m_items.size(); ++i) {
        if (m_items[i].id == id) {
            beginRemoveRows(QModelIndex(), i, i);
            m_items.removeAt(i);
            endRemoveRows();
            emit totalCountChanged();
            emit activeToastCountChanged();
            emit NotificationClosed(id, 2);
            break;
        }
    }
}

void NotificationDaemon::clearAll() {
    beginResetModel();
    m_items.clear();
    endResetModel();
    emit totalCountChanged();
    emit activeToastCountChanged();
}

void NotificationDaemon::CloseNotification(uint id) { removeNotification(id); }

QStringList NotificationDaemon::GetCapabilities() {
    return {QStringLiteral("body"), QStringLiteral("body-markup"),
            QStringLiteral("persistence"), QStringLiteral("icon-static")};
}

QString NotificationDaemon::GetServerInformation(QString &vendor, QString &version, QString &specVersion) {
    vendor = QStringLiteral("HoneycombOS");
    version = QStringLiteral("3.0.0");
    specVersion = QStringLiteral("1.2");
    return QStringLiteral("Honeycomb Notification Daemon");
}
