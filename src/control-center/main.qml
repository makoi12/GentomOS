import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    width: 960
    height: 620
    visible: true
    title: "GentomOS v0.21 Control Center"
    color: "#0B1120"

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 14

        Label {
            text: "GentomOS v0.21 Control Center"
            font.pixelSize: 24
            font.bold: true
            color: "#38BDF8"
        }
        Label {
            text: "• Display Server: KDE Plasma 6 Wayland + Breeze Wayland SDDM"
            color: "#F8FAFC"
        }
        Label {
            text: "• Android 17 Runtime: GentomDroid Hidden Engine (KVM/VirGL + ADB + scrcpy)"
            color: "#F8FAFC"
        }
    }
}
