#include "ShellController.h"
#include "IconProvider.h"
#include "AppModel.h"
#include "WindowModel.h"
#include "NotificationDaemon.h"
#include "SystemBackend.h"
#include <LayerShellQt/Window>
#include <KWindowEffects>
#include <KX11Extras>
#include <QQmlContext>
#include <QQmlEngine>
#include <QGuiApplication>
#include <QPainterPath>
#include <QDBusConnection>

ShellController::ShellController(AppModel *apps, WindowModel *wins, NotificationDaemon *notifs, SystemBackend *sys, QObject *parent)
    : QObject(parent), m_apps(apps), m_wins(wins), m_notifs(notifs), m_sys(sys) {
    auto bus = QDBusConnection::sessionBus();
    bus.registerService(QStringLiteral("org.honeycomb.Shell"));
    bus.registerObject(QStringLiteral("/Shell"), this, QDBusConnection::ExportAllSlots);
}

static bool isWaylandSession() {
    return QGuiApplication::platformName().startsWith(QLatin1String("wayland"));
}

QQuickView *ShellController::createLayerView(const QUrl &source, const QString &scope, QScreen *screen) {
    auto *view = new QQuickView();
    if (screen) view->setScreen(screen);
    view->engine()->addImageProvider(QStringLiteral("icon"), new IconProvider());
    view->rootContext()->setContextProperty(QStringLiteral("AppModel"), m_apps);
    view->rootContext()->setContextProperty(QStringLiteral("WindowModel"), m_wins);
    view->rootContext()->setContextProperty(QStringLiteral("NotificationModel"), m_notifs);
    view->rootContext()->setContextProperty(QStringLiteral("SystemBackend"), m_sys);
    view->rootContext()->setContextProperty(QStringLiteral("Shell"), this);

    view->setColor(Qt::transparent);
    view->setResizeMode(QQuickView::SizeRootObjectToView);
    view->setSource(source);
    view->create();

    if (isWaylandSession()) {
        if (auto *lw = LayerShellQt::Window::get(view)) lw->setScope(scope);
    } else {
        view->setFlags(Qt::FramelessWindowHint | Qt::WindowDoesNotAcceptFocus);
    }
    return view;
}

void ShellController::applyRoundedBlur(QQuickView *view, const QRect &rect, qreal radius) {
    if (!view || rect.width() <= 0 || rect.height() <= 0) return;
    QPainterPath path;
    path.addRoundedRect(QRectF(rect), radius, radius);
    KWindowEffects::enableBlurBehind(view, true, QRegion(path.toFillPolygon().toPolygon()));
}

void ShellController::createScreenLayers(QScreen *screen) {
    if (!screen || m_desktopViews.contains(screen)) return;
    const QRect g = screen->geometry();
    const bool wayland = isWaylandSession();

    auto *desk = createLayerView(QUrl(QStringLiteral("qrc:/qml/Desktop.qml")), QStringLiteral("honeycomb-desktop"), screen);
    desk->setGeometry(g);
    if (wayland) {
        if (auto *lw = LayerShellQt::Window::get(desk)) {
            lw->setLayer(LayerShellQt::Window::LayerBackground);
            lw->setAnchors(LayerShellQt::Window::Anchors(
                LayerShellQt::Window::AnchorTop | LayerShellQt::Window::AnchorBottom |
                LayerShellQt::Window::AnchorLeft | LayerShellQt::Window::AnchorRight));
            lw->setExclusiveZone(-1);
            lw->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);
        }
    } else {
        desk->setFlags(Qt::FramelessWindowHint | Qt::WindowDoesNotAcceptFocus | Qt::WindowStaysOnBottomHint);
        KX11Extras::setType(desk->winId(), NET::Desktop);
    }
    desk->show();
    m_desktopViews.insert(screen, desk);

    auto *bar = createLayerView(QUrl(QStringLiteral("qrc:/qml/TopBar.qml")), QStringLiteral("honeycomb-topbar"), screen);
    if (wayland) {
        bar->resize(g.width(), 34);
        if (auto *lw = LayerShellQt::Window::get(bar)) {
            lw->setLayer(LayerShellQt::Window::LayerTop);
            lw->setAnchors(LayerShellQt::Window::Anchors(
                LayerShellQt::Window::AnchorTop | LayerShellQt::Window::AnchorLeft | LayerShellQt::Window::AnchorRight));
            lw->setMargins(QMargins(0, 0, 0, 0));
            lw->setExclusiveZone(34);
            lw->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);
        }
    } else {
        bar->setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::WindowDoesNotAcceptFocus);
        bar->setGeometry(g.x(), g.y(), g.width(), 34);
        KX11Extras::setType(bar->winId(), NET::Dock);
        KX11Extras::setStrut(bar->winId(), 0, 0, 34, 0);
    }
    bar->show();
    applyRoundedBlur(bar, QRect(0, 0, bar->width(), bar->height()), 0);
    connect(bar, &QQuickView::widthChanged, this, [this, bar]() {
        applyRoundedBlur(bar, QRect(0, 0, bar->width(), bar->height()), 0);
    });
    m_topBarViews.insert(screen, bar);
}

void ShellController::removeScreenLayers(QScreen *screen) {
    if (auto *d = m_desktopViews.take(screen)) d->deleteLater();
    if (auto *b = m_topBarViews.take(screen)) b->deleteLater();
}

void ShellController::initShellWindows() {
    for (QScreen *scr : QGuiApplication::screens()) createScreenLayers(scr);
    connect(qGuiApp, &QGuiApplication::screenAdded, this, &ShellController::createScreenLayers);
    connect(qGuiApp, &QGuiApplication::screenRemoved, this, &ShellController::removeScreenLayers);

    QScreen *primary = QGuiApplication::primaryScreen();
    const QRect pg = primary ? primary->geometry() : QRect(0, 0, 1280, 720);
    const bool wayland = isWaylandSession();

    m_dockView = createLayerView(QUrl(QStringLiteral("qrc:/qml/Dock.qml")), QStringLiteral("honeycomb-dock"), primary);
    m_dockView->resize(560, 108);
    if (wayland) {
        if (auto *lw = LayerShellQt::Window::get(m_dockView)) {
            lw->setLayer(LayerShellQt::Window::LayerTop);
            lw->setAnchors(LayerShellQt::Window::AnchorBottom);
            lw->setMargins(QMargins(0, 0, 0, 8));
            lw->setExclusiveZone(82);
            lw->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);
        }
    } else {
        m_dockView->setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::WindowDoesNotAcceptFocus);
        m_dockView->setPosition(pg.x() + (pg.width() - 560) / 2, pg.y() + pg.height() - 116);
        KX11Extras::setType(m_dockView->winId(), NET::Dock);
    }
    m_dockView->show();

    m_launcherView = createLayerView(QUrl(QStringLiteral("qrc:/qml/Launcher.qml")), QStringLiteral("honeycomb-launcher"), primary);
    m_launcherView->resize(660, 540);
    if (wayland) {
        if (auto *lw = LayerShellQt::Window::get(m_launcherView)) {
            lw->setLayer(LayerShellQt::Window::LayerOverlay);
            lw->setAnchors(LayerShellQt::Window::AnchorBottom);
            lw->setMargins(QMargins(0, 0, 0, 92));
            lw->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityOnDemand);
        }
    } else {
        m_launcherView->setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::Tool);
        m_launcherView->setPosition(pg.x() + (pg.width() - 660) / 2, pg.y() + pg.height() - 632);
    }

    m_controlView = createLayerView(QUrl(QStringLiteral("qrc:/qml/ControlCenter.qml")), QStringLiteral("honeycomb-control"), primary);
    m_controlView->resize(368, 560);
    if (wayland) {
        if (auto *lw = LayerShellQt::Window::get(m_controlView)) {
            lw->setLayer(LayerShellQt::Window::LayerOverlay);
            lw->setAnchors(LayerShellQt::Window::Anchors(LayerShellQt::Window::AnchorTop | LayerShellQt::Window::AnchorRight));
            lw->setMargins(QMargins(0, 48, 12, 0));
            lw->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityOnDemand);
        }
    } else {
        m_controlView->setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::Tool);
        m_controlView->setPosition(pg.x() + pg.width() - 380, pg.y() + 44);
    }

    m_calendarView = createLayerView(QUrl(QStringLiteral("qrc:/qml/CalendarDrawer.qml")), QStringLiteral("honeycomb-calendar"), primary);
    m_calendarView->resize(360, 460);
    if (wayland) {
        if (auto *lw = LayerShellQt::Window::get(m_calendarView)) {
            lw->setLayer(LayerShellQt::Window::LayerOverlay);
            lw->setAnchors(LayerShellQt::Window::AnchorTop);
            lw->setMargins(QMargins(0, 48, 0, 0));
            lw->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityOnDemand);
        }
    } else {
        m_calendarView->setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::Tool);
        m_calendarView->setPosition(pg.x() + (pg.width() - 360) / 2, pg.y() + 44);
    }

    m_notifyView = createLayerView(QUrl(QStringLiteral("qrc:/qml/Notifications.qml")), QStringLiteral("honeycomb-notify"), primary);
    m_notifyView->resize(350, 96);
    if (wayland) {
        if (auto *lw = LayerShellQt::Window::get(m_notifyView)) {
            lw->setLayer(LayerShellQt::Window::LayerOverlay);
            lw->setAnchors(LayerShellQt::Window::Anchors(LayerShellQt::Window::AnchorTop | LayerShellQt::Window::AnchorRight));
            lw->setMargins(QMargins(0, 50, 14, 0));
            lw->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);
        }
    } else {
        m_notifyView->setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::WindowDoesNotAcceptFocus);
        m_notifyView->setPosition(pg.x() + pg.width() - 364, pg.y() + 46);
    }
    connect(m_notifs, &NotificationDaemon::activeToastCountChanged, this, &ShellController::syncToastLayer);
}

void ShellController::syncToastLayer() {
    const int n = qMin(4, m_notifs->activeToastCount());
    if (n <= 0) {
        m_notifyView->hide();
        return;
    }
    m_notifyView->resize(350, n * 92);
    m_notifyView->show();
    applyRoundedBlur(m_notifyView, QRect(0, 0, m_notifyView->width(), m_notifyView->height()), 18);
}

void ShellController::updateDockGeometry(int pillWidth, int pillHeight) {
    if (!m_dockView || pillWidth <= 0) return;
    const int winW = qMax(pillWidth + 240, 560);
    const int winH = pillHeight + 60;
    m_dockView->resize(winW, winH);
    if (!isWaylandSession()) {
        QScreen *primary = QGuiApplication::primaryScreen();
        const QRect pg = primary ? primary->geometry() : QRect(0, 0, 1280, 720);
        m_dockView->setPosition(pg.x() + (pg.width() - winW) / 2, pg.y() + pg.height() - winH - 8);
    }
    applyRoundedBlur(m_dockView, QRect((winW - pillWidth) / 2, winH - pillHeight - 6, pillWidth, pillHeight), 20);
}

void ShellController::toggleLauncher() {
    m_controlView->hide(); m_calendarView->hide();
    if (m_launcherView->isVisible()) m_launcherView->hide();
    else {
        m_apps->setFilter(QString());
        m_launcherView->show();
        applyRoundedBlur(m_launcherView, QRect(0, 0, m_launcherView->width(), m_launcherView->height()), 26);
    }
}

void ShellController::toggleControlCenter() {
    m_launcherView->hide(); m_calendarView->hide();
    if (m_controlView->isVisible()) m_controlView->hide();
    else {
        m_controlView->show();
        applyRoundedBlur(m_controlView, QRect(0, 0, m_controlView->width(), m_controlView->height()), 24);
    }
}

void ShellController::toggleCalendar() {
    m_launcherView->hide(); m_controlView->hide();
    if (m_calendarView->isVisible()) m_calendarView->hide();
    else {
        m_calendarView->show();
        applyRoundedBlur(m_calendarView, QRect(0, 0, m_calendarView->width(), m_calendarView->height()), 22);
    }
}

void ShellController::hidePopups() {
    m_launcherView->hide(); m_controlView->hide(); m_calendarView->hide();
}
