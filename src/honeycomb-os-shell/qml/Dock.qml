import QtQuick
import QtQuick.Layouts

Item {
    id: dockRoot
    property int pillW: Math.max(220, Math.min(1400, Math.round(dockRow.implicitWidth + 24)))
    property int pillH: SystemBackend.dockIconSize + 18
    property string hoveredLabel: ""

    onPillWChanged: Shell.updateDockGeometry(pillW, pillH)
    onPillHChanged: Shell.updateDockGeometry(pillW, pillH)
    Component.onCompleted: Shell.updateDockGeometry(pillW, pillH)

    // Floating tooltip with generous width so names are never clipped
    Rectangle {
        z: 100
        visible: opacity > 0.01
        opacity: dockRoot.hoveredLabel.length > 0 ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutQuad } }
        anchors.horizontalCenter: dockPill.horizontalCenter
        anchors.bottom: dockPill.top; anchors.bottomMargin: 10
        width: Math.min(480, tipText.implicitWidth + 26); height: 28; radius: 9
        color: SystemBackend.darkMode ? Qt.rgba(0.12, 0.14, 0.19, 0.94) : Qt.rgba(0.96, 0.97, 0.99, 0.96)
        border.width: 1; border.color: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.12)
        Text {
            id: tipText
            anchors.centerIn: parent
            width: Math.min(454, implicitWidth)
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: dockRoot.hoveredLabel
            color: SystemBackend.darkMode ? "#FFFFFF" : "#111622"
            font.pixelSize: 12; font.weight: Font.Medium
        }
    }

    LiquidGlass {
        id: dockPill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 6
        width: dockRoot.pillW; height: dockRoot.pillH; glassRadius: 20

        RowLayout {
            id: dockRow; anchors.centerIn: parent; spacing: 8

            Repeater {
                model: [
                    { name: "Files", icon: "system-file-manager", cmd: "dolphin || thunar || nautilus" },
                    { name: "Kitty", icon: "kitty", cmd: "kitty || konsole || x-terminal-emulator" },
                    { name: "Firefox", icon: "firefox-esr", cmd: "firefox-esr || firefox || chromium" }
                ]
                delegate: Item {
                    width: SystemBackend.dockIconSize + 4; height: SystemBackend.dockIconSize + 8
                    Image {
                        anchors.centerIn: parent; width: SystemBackend.dockIconSize; height: SystemBackend.dockIconSize
                        source: "image://icon/" + modelData.icon
                        scale: pinM.containsMouse ? 1.22 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.25 } }
                    }
                    MouseArea {
                        id: pinM; anchors.fill: parent; hoverEnabled: true
                        onEntered: dockRoot.hoveredLabel = modelData.name
                        onExited: dockRoot.hoveredLabel = ""
                        onClicked: AppModel.launch(modelData.cmd)
                    }
                }
            }

            Rectangle {
                width: 1; height: SystemBackend.dockIconSize * 0.72
                color: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.16)
                visible: WindowModel.count > 0
            }

            Repeater {
                model: WindowModel
                delegate: Item {
                    visible: winTitle.length > 0
                    width: winTitle.length > 0 ? (SystemBackend.dockIconSize + 6) : 0; height: SystemBackend.dockIconSize + 10
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top; anchors.topMargin: 2
                        width: SystemBackend.dockIconSize - 2; height: SystemBackend.dockIconSize - 2
                        source: "image://icon/" + (winClass.length > 0 ? winClass : "application-x-executable")
                        opacity: winMinimized ? 0.72 : 1.0
                        scale: wM.containsMouse ? 1.20 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.25 } }
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 1
                        width: winActive ? 10 : 4; height: 4; radius: 2
                        color: winActive ? SystemBackend.accentColor : (SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.80) : Qt.rgba(0.1, 0.15, 0.2, 0.80))
                        Behavior on width { NumberAnimation { duration: 140 } }
                    }
                    MouseArea {
                        id: wM; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onEntered: dockRoot.hoveredLabel = winTitle
                        onExited: dockRoot.hoveredLabel = ""
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.MiddleButton) WindowModel.closeWindow(winId);
                            else WindowModel.toggleWindow(winId);
                        }
                    }
                }
            }
        }
    }
}
