#pragma once
#include <QAbstractListModel>

struct WindowItem {
    QString id;
    QString title;
    QString appClass;
    bool minimized = false;
    bool active = false;
};

class WindowModel : public QAbstractListModel {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.honeycomb.WindowManager")
    Q_PROPERTY(QString activeTitle READ activeTitle NOTIFY activeWindowChanged)
    Q_PROPERTY(QString activeId READ activeId NOTIFY activeWindowChanged)
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)
public:
    enum Roles { IdRole = Qt::UserRole + 1, TitleRole, AppClassRole, MinimizedRole, ActiveRole };

    explicit WindowModel(QObject *parent = nullptr);
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    QString activeTitle() const { return m_activeTitle; }
    QString activeId() const { return m_activeId; }

    Q_INVOKABLE void toggleWindow(const QString &id);
    Q_INVOKABLE void minimizeWindow(const QString &id);
    Q_INVOKABLE void maximizeWindow(const QString &id);
    Q_INVOKABLE void closeWindow(const QString &id);

public slots:
    Q_SCRIPTABLE void onWindowAdded(const QString &id, const QString &title, const QString &appClass, bool minimized);
    Q_SCRIPTABLE void onWindowRemoved(const QString &id);
    Q_SCRIPTABLE void onWindowActivated(const QString &id);
    Q_SCRIPTABLE void onWindowUpdated(const QString &id, const QString &title, bool minimized);

signals:
    void activeWindowChanged();
    void countChanged();

private:
    void runKWinAction(const QString &id, const QString &jsBody);
    QList<WindowItem> m_windows;
    QString m_activeTitle = QStringLiteral("Honeycomb DE");
    QString m_activeId;
};
