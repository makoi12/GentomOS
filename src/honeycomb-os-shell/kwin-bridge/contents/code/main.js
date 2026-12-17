function isIgnoredWindow(win) {
    if (!win || !win.normalWindow || win.skipTaskbar || win.desktopWindow || win.dock || win.utility || win.splash) return true;
    var cls = String(win.resourceClass || "").toLowerCase();
    var cap = String(win.caption || "").trim().toLowerCase();
    if (!cap && !cls) return true;
    var blocked = [
        "honeycomb", "plasmashell", "kwin", "ksmserver", "kscreenlocker",
        "polkit", "xwaylandvideobridge", "kded", "krunner", "org.kde.polkit",
        "org.honeycomb", "sddm", "nm-applet", "blueman-tray"
    ];
    for (var i = 0; i < blocked.length; i++) {
        if (cls.indexOf(blocked[i]) !== -1) return true;
    }
    return false;
}

function sendWin(method, win) {
    if (isIgnoredWindow(win)) return;
    callDBus("org.honeycomb.Shell", "/WindowManager", "org.honeycomb.WindowManager", method,
             win.internalId.toString(), String(win.caption), String(win.resourceClass), Boolean(win.minimized));
}

function sendWinUpdate(win) {
    if (isIgnoredWindow(win)) return;
    callDBus("org.honeycomb.Shell", "/WindowManager", "org.honeycomb.WindowManager", "onWindowUpdated",
             win.internalId.toString(), String(win.caption), Boolean(win.minimized));
}

function hookWindow(win) {
    if (isIgnoredWindow(win)) return;
    sendWin("onWindowAdded", win);
    win.captionChanged.connect(function() { sendWinUpdate(win); });
    win.minimizedChanged.connect(function() { sendWinUpdate(win); });
}

var existing = workspace.windowList();
for (var i = 0; i < existing.length; i++) hookWindow(existing[i]);

workspace.windowAdded.connect(hookWindow);
workspace.windowRemoved.connect(function(win) {
    if (!win) return;
    callDBus("org.honeycomb.Shell", "/WindowManager", "org.honeycomb.WindowManager", "onWindowRemoved", win.internalId.toString());
});
workspace.windowActivated.connect(function(win) {
    callDBus("org.honeycomb.Shell", "/WindowManager", "org.honeycomb.WindowManager", "onWindowActivated", win ? win.internalId.toString() : "");
});

registerShortcut("HoneycombLauncher", "Honeycomb: Launcher", "Alt+Space", function() {
    callDBus("org.honeycomb.Shell", "/Shell", "org.honeycomb.ShellControl", "toggleLauncher");
});
registerShortcut("HoneycombControlCenter", "Honeycomb: Control Center", "Alt+C", function() {
    callDBus("org.honeycomb.Shell", "/Shell", "org.honeycomb.ShellControl", "toggleControlCenter");
});
registerShortcut("HoneycombCalendar", "Honeycomb: Notifications & Calendar", "Alt+N", function() {
    callDBus("org.honeycomb.Shell", "/Shell", "org.honeycomb.ShellControl", "toggleCalendar");
});
