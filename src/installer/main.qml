import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    width: 960
    height: 640
    visible: true
    title: "GentomOS v0.11 Installer"
    color: "#0F172A"

    Rectangle {
        anchors.fill: parent
        anchors.margins: 20
        radius: 24
        color: "#B81E293B"
        border.color: "#40FFFFFF"

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 16

            Label {
                text: "GentomOS v0.11"
                font.pixelSize: 30
                font.bold: true
                color: "#38BDF8"
                Layout.alignment: Qt.AlignHCenter
            }
            Label {
                text: "KDE Plasma 6 Wayland • Breeze Wayland SDDM • GentomDroid Android 17"
                color: "#F8FAFC"
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }
}
