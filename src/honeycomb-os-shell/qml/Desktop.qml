import QtQuick
import QtQuick.Controls

Rectangle {
    gradient: Gradient {
        GradientStop { position: 0.0; color: SystemBackend.darkMode ? "#090E1B" : "#B8D0EC" }
        GradientStop { position: 0.55; color: SystemBackend.darkMode ? "#13223D" : "#D6E5F7" }
        GradientStop { position: 1.0; color: SystemBackend.darkMode ? "#070B14" : "#E8DDF2" }
    }

    Image {
        anchors.fill: parent
        visible: SystemBackend.wallpaperPath.length > 0
        source: SystemBackend.wallpaperPath.length > 0 ? "file://" + SystemBackend.wallpaperPath : ""
        fillMode: Image.PreserveAspectCrop; asynchronous: true
    }

    Rectangle {
        visible: SystemBackend.wallpaperPath.length === 0
        width: parent.width * 0.55; height: width; radius: width / 2
        x: parent.width * 0.10; y: parent.height * 0.08
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(Qt.color(SystemBackend.accentColor).r, Qt.color(SystemBackend.accentColor).g, Qt.color(SystemBackend.accentColor).b, 0.28) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Canvas {
        id: hexMesh; anchors.fill: parent
        visible: SystemBackend.showHoneycombGrid
        opacity: SystemBackend.darkMode ? 0.09 : 0.15
        onPaint: {
            var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height);
            ctx.strokeStyle = SystemBackend.accentColor; ctx.lineWidth = 1.0;
            var r = 44, dx = r * 1.5, dy = r * Math.sqrt(3);
            for (var c = 0; c * dx < width + r; c++) {
                for (var row = 0; row * dy < height + r; row++) {
                    var cx = c * dx, cy = row * dy + (c % 2 === 1 ? dy / 2 : 0);
                    ctx.beginPath();
                    for (var i = 0; i < 6; i++) {
                        var a = (Math.PI / 3) * i;
                        var px = cx + r * Math.cos(a), py = cy + r * Math.sin(a);
                        if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
                    }
                    ctx.closePath(); ctx.stroke();
                }
            }
        }
        Connections { target: SystemBackend; function onAppearanceChanged() { hexMesh.requestPaint(); } }
    }

    MouseArea {
        anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) contextMenu.popup(mouse.x, mouse.y);
            else Shell.hidePopups();
        }
    }

    Menu {
        id: contextMenu
        MenuItem { text: "Open Terminal"; onTriggered: AppModel.launch("kitty || konsole || x-terminal-emulator") }
        MenuItem { text: "File Manager"; onTriggered: AppModel.launch("dolphin || thunar || nautilus") }
        MenuSeparator {}
        MenuItem { text: "Glass & Wallpaper Settings"; onTriggered: Shell.toggleControlCenter() }
        MenuItem { text: "Toggle Honeycomb Grid"; onTriggered: SystemBackend.showHoneycombGrid = !SystemBackend.showHoneycombGrid }
        MenuItem { text: "Refresh Applications"; onTriggered: AppModel.reload() }
    }
}
