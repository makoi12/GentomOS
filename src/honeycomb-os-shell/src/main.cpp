#include <QApplication>
#include <LayerShellQt/Shell>
#include "AppModel.h"
#include "WindowModel.h"
#include "NotificationDaemon.h"
#include "SystemBackend.h"
#include "ShellController.h"

int main(int argc, char *argv[]) {
    const QByteArray sessType = qgetenv("XDG_SESSION_TYPE");
    const QByteArray qpaPlat = qgetenv("QT_QPA_PLATFORM");
    if (sessType == "wayland" || qpaPlat.startsWith("wayland")) {
        LayerShellQt::Shell::useLayerShell();
    }
    QApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("honeycomb-shell"));
    app.setOrganizationName(QStringLiteral("HoneycombDE"));

    AppModel apps;
    WindowModel wins;
    NotificationDaemon notifs;
    SystemBackend sys;
    ShellController shell(&apps, &wins, &notifs, &sys);
    shell.initShellWindows();

    return app.exec();
}
