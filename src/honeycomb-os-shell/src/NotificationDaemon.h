#pragma once
#include <QAbstractListModel>
#include <QVariantMap>
#include <QSettings>

struct NotificationEntry {
    uint id;
    QString appName;
    QString appIcon;
    QString summary;
    QString body;
    QString timestamp;
    bool toastVisible = true;
};

class NotificationDaemon : public QAbstractListModel {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.Notifications")
    Q_PROPERTY(int activeToastCount READ activeToastCount NOTIFY activeToastCountChanged)
    Q_PROPERTY(int totalCount READ rowCount NOTIFY totalCountChanged)
    Q_PROPERTY(bool doNotDisturb READ doNotDisturb WRITE setDoNotDisturb NOTIFY doNotDisturbChanged)

public:
    enum Roles {
        IdRole = Qt::UserRole + 1,
        AppNameRole,
        IconRole,
        SummaryRole,
        BodyRole,
        TimeRole,
        ToastVisibleRole
    };

    explicit NotificationDaemon(QObject *parent = nullptr);
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    int activeToastCount() const;
    bool doNotDisturb() const { return m_dnd; }
    void setDoNotDisturb(bool v);

    Q_INVOKABLE void dismissToast(uint id);
    Q_INVOKABLE void removeNotification(uint id);
    Q_INVOKABLE void clearAll();

public slots:
    Q_SCRIPTABLE uint Notify(const QString &appName, uint replacesId, const QString &appIcon,
                             const QString &summary, const QString &body, const QStringList &actions,
                             const QVariantMap &hints, int expireTimeout);
    Q_SCRIPTABLE void CloseNotification(uint id);
    Q_SCRIPTABLE QStringList GetCapabilities();
    Q_SCRIPTABLE QString GetServerInformation(QString &vendor, QString &version, QString &specVersion);

signals:
    void NotificationClosed(uint id, uint reason);
    void ActionInvoked(uint id, const QString &actionKey);
    void activeToastCountChanged();
    void totalCountChanged();
    void doNotDisturbChanged();

private:
    QSettings m_settings;
    QList<NotificationEntry> m_items;
    uint m_nextId = 1;
    bool m_dnd = false;
};
