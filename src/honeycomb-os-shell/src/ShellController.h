#pragma once
#include <QObject>
#include <QQuickView>
#include <QScreen>
#include <QHash>

class AppModel;
class WindowModel;
class NotificationDaemon;
class SystemBackend;

class ShellController : public QObject {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.honeycomb.ShellControl")
public:
    ShellController(AppModel *apps, WindowModel *wins, NotificationDaemon *notifs, SystemBackend *sys, QObject *parent = nullptr);
    void initShellWindows();

    Q_INVOKABLE void updateDockGeometry(int pillWidth, int pillHeight);

public slots:
    Q_SCRIPTABLE void toggleLauncher();
    Q_SCRIPTABLE void toggleControlCenter();
    Q_SCRIPTABLE void toggleCalendar();
    Q_SCRIPTABLE void hidePopups();

private:
    QQuickView *createLayerView(const QUrl &source, const QString &scope, QScreen *screen);
    void createScreenLayers(QScreen *screen);
    void removeScreenLayers(QScreen *screen);
    void applyRoundedBlur(QQuickView *view, const QRect &rect, qreal radius);
    void syncToastLayer();

    AppModel *m_apps;
    WindowModel *m_wins;
    NotificationDaemon *m_notifs;
    SystemBackend *m_sys;

    QHash<QScreen *, QQuickView *> m_desktopViews;
    QHash<QScreen *, QQuickView *> m_topBarViews;
    QQuickView *m_dockView = nullptr;
    QQuickView *m_launcherView = nullptr;
    QQuickView *m_controlView = nullptr;
    QQuickView *m_calendarView = nullptr;
    QQuickView *m_notifyView = nullptr;
};
