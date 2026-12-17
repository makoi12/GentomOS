import QtQuick
import QtQuick.Layouts

Item {
    property color fg: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.94) : Qt.rgba(0.08, 0.10, 0.15, 0.92)
    property color subFg: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.76) : Qt.rgba(0.08, 0.10, 0.15, 0.70)
    property color pillHover: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.08)

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: SystemBackend.darkMode ? Qt.rgba(0.06, 0.07, 0.10, 0.56) : Qt.rgba(0.96, 0.97, 0.99, 0.68)
            }
            GradientStop {
                position: 1.0
                color: SystemBackend.darkMode ? Qt.rgba(0.06, 0.07, 0.10, 0.40) : Qt.rgba(0.95, 0.96, 0.98, 0.54)
            }
        }

        // Subtle bottom hairline
        Rectangle {
            anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right
            height: 1
            color: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.08)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8

            // GentomOS Logo Button (Left Corner)
            Rectangle {
                width: 30; height: 24; radius: 7
                color: logoM.containsMouse ? pillHover : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                Image {
                    anchors.centerIn: parent; width: 17; height: 17
                    source: "qrc:/assets/gentomos-logo.png"
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
                MouseArea { id: logoM; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.toggleLauncher() }
            }

            // Active App / Shell Name
            Text {
                text: WindowModel.activeTitle
                color: fg
                font.bold: true
                font.pixelSize: 13
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.minimumWidth: 60
                Layout.maximumWidth: 260
            }

            Item { Layout.fillWidth: true }

            // Trailing Menu Bar Extras
            // Wi-Fi / Network status pill (bounded + elided so long names never overlap)
            Rectangle {
                Layout.preferredWidth: Math.min(130, netText.implicitWidth + 24)
                Layout.preferredHeight: 24
                radius: 7
                clip: true
                color: netM.containsMouse ? pillHover : "transparent"
                Row {
                    anchors.centerIn: parent; spacing: 5
                    Rectangle {
                        width: 7; height: 7; radius: 4; anchors.verticalCenter: parent.verticalCenter
                        color: SystemBackend.wifiEnabled ? "#30D158" : Qt.rgba(fg.r, fg.g, fg.b, 0.35)
                    }
                    Text {
                        id: netText
                        width: Math.min(102, implicitWidth)
                        text: SystemBackend.networkName
                        color: subFg
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }
                MouseArea { id: netM; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.toggleControlCenter() }
            }

            // Keyboard Language Switcher (EN / AR)
            Rectangle {
                Layout.preferredWidth: langLbl.implicitWidth + 14
                Layout.preferredHeight: 22
                radius: 6
                color: langM.containsMouse ? pillHover : Qt.rgba(fg.r, fg.g, fg.b, 0.08)
                Text {
                    id: langLbl
                    anchors.centerIn: parent
                    text: SystemBackend.keyboardLayout
                    color: fg
                    font.pixelSize: 11
                    font.bold: true
                }
                MouseArea { id: langM; anchors.fill: parent; hoverEnabled: true; onClicked: SystemBackend.toggleKeyboardLayout() }
            }

            // Battery (hidden automatically when no physical battery is present)
            Text {
                visible: SystemBackend.hasBattery
                text: (SystemBackend.charging ? "⚡" : "") + SystemBackend.battery + "%"
                color: subFg
                font.pixelSize: 12
            }

            // Control Center icon (two macOS pill toggles)
            Rectangle {
                width: 30; height: 24; radius: 7
                color: ccM.containsMouse ? pillHover : "transparent"
                Column {
                    anchors.centerIn: parent; spacing: 3
                    Rectangle {
                        width: 14; height: 5; radius: 3
                        color: "transparent"; border.width: 1.2; border.color: fg
                        Rectangle { width: 4; height: 4; radius: 2; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: fg }
                    }
                    Rectangle {
                        width: 14; height: 5; radius: 3
                        color: "transparent"; border.width: 1.2; border.color: fg
                        Rectangle { width: 4; height: 4; radius: 2; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; color: fg }
                    }
                }
                MouseArea { id: ccM; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.toggleControlCenter() }
            }

            // Date & Time + Notification indicator
            Rectangle {
                Layout.preferredWidth: clockRow.implicitWidth + 16; Layout.preferredHeight: 24; radius: 7; clip: true
                color: clkM.containsMouse ? pillHover : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                Row {
                    id: clockRow
                    anchors.centerIn: parent; spacing: 6
                    Rectangle {
                        visible: NotificationModel.totalCount > 0
                        width: 6; height: 6; radius: 3; anchors.verticalCenter: parent.verticalCenter
                        color: NotificationModel.doNotDisturb ? "#FF9F0A" : SystemBackend.accentColor
                    }
                    Text {
                        id: clockLbl
                        color: fg; font.pixelSize: 12; font.weight: Font.Medium
                        text: Qt.formatDateTime(new Date(), "ddd d MMM  h:mm AP")
                        Timer { interval: 5000; running: true; repeat: true; onTriggered: clockLbl.text = Qt.formatDateTime(new Date(), "ddd d MMM  h:mm AP") }
                    }
                }
                MouseArea { id: clkM; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.toggleCalendar() }
            }
        }
    }
}
