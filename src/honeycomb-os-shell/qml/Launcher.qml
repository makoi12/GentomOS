import QtQuick
import QtQuick.Layouts

Item {
    property color fg: SystemBackend.darkMode ? "#FFFFFF" : "#111622"
    property color subFg: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.65) : Qt.rgba(0.08, 0.10, 0.16, 0.65)
    property color pillBg: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)

    LiquidGlass {
        id: launcherCard
        anchors.fill: parent; glassRadius: 22; extraOpacity: 0.20
        opacity: visible ? 1.0 : 0.0
        scale: visible ? 1.0 : 0.94
        transform: Translate { id: launcherSlide; y: 0 }
        Behavior on opacity { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
        onVisibleChanged: {
            if (visible) { launcherSlide.y = 14; launcherAnim.restart(); }
        }
        NumberAnimation { id: launcherAnim; target: launcherSlide; property: "y"; from: 14; to: 0; duration: 220; easing.type: Easing.OutCubic }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 18; spacing: 12

            // Windows-style Start Search Bar
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 40; radius: 12
                color: pillBg
                border.width: 1; border.color: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.10)

                TextInput {
                    id: searchInput
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter; color: fg; font.pixelSize: 13; focus: true
                    onTextChanged: AppModel.filter = text
                    Keys.onEscapePressed: Shell.hidePopups()
                    Keys.onReturnPressed: { AppModel.launchFirst(); Shell.hidePopups(); }

                    Text {
                        anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                        text: "Search apps and settings..."
                        color: subFg
                        font.pixelSize: 13
                        visible: searchInput.text.length === 0
                    }
                }
            }

            // Category Filter Tabs
            RowLayout {
                Layout.fillWidth: true; spacing: 6
                Repeater {
                    model: [
                        { id: "All", label: "All" }, { id: "Internet", label: "Internet" },
                        { id: "Dev", label: "Dev" }, { id: "Media", label: "Media" },
                        { id: "System", label: "System" }, { id: "Apps", label: "Other" }
                    ]
                    delegate: Rectangle {
                        Layout.preferredHeight: 26; Layout.preferredWidth: catTxt.implicitWidth + 20; radius: 10
                        color: AppModel.category === modelData.id ? SystemBackend.accentColor : pillBg
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Text {
                            id: catTxt; anchors.centerIn: parent; text: modelData.label
                            color: AppModel.category === modelData.id ? "#0B1020" : fg
                            font.pixelSize: 12; font.bold: AppModel.category === modelData.id
                        }
                        MouseArea { anchors.fill: parent; onClicked: AppModel.category = modelData.id }
                    }
                }
                Item { Layout.fillWidth: true }
                Text { text: AppModel.count + " apps"; color: subFg; font.pixelSize: 11 }
            }

            // Windows 11-style Apps Grid
            GridView {
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                cellWidth: 118; cellHeight: 108; model: AppModel
                delegate: Rectangle {
                    width: 110; height: 100; radius: 14
                    color: appM.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
                    border.width: appM.containsMouse ? 1 : 0; border.color: Qt.rgba(1, 1, 1, 0.22)
                    Column {
                        anchors.centerIn: parent; spacing: 6
                        Image { anchors.horizontalCenter: parent.horizontalCenter; width: 42; height: 42; source: "image://icon/" + appIcon }
                        Text {
                            width: 98; horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                            text: appName; color: fg; font.pixelSize: 11
                        }
                    }
                    MouseArea { id: appM; anchors.fill: parent; hoverEnabled: true; onClicked: { AppModel.launch(appExec, appTerminal); Shell.hidePopups(); } }
                }
            }

            // Windows-style Bottom User & Power Footer
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 46; radius: 14
                color: SystemBackend.darkMode ? Qt.rgba(0, 0, 0, 0.24) : Qt.rgba(0, 0, 0, 0.05)
                border.width: 1; border.color: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.08)

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10; spacing: 8
                    Rectangle {
                        width: 26; height: 26; radius: 13; color: SystemBackend.accentColor
                        Text { anchors.centerIn: parent; text: "G"; color: "#0B1020"; font.bold: true; font.pixelSize: 13 }
                    }
                    Text { text: "GentomOS 0.21"; color: fg; font.bold: true; font.pixelSize: 12 }
                    Item { Layout.fillWidth: true }

                    Repeater {
                        model: [
                            { label: "Lock", act: 0 },
                            { label: "Log Out", act: 3 },
                            { label: "Restart", act: 1 },
                            { label: "Shut Down", act: 2 }
                        ]
                        delegate: Rectangle {
                            Layout.preferredWidth: pTxt.implicitWidth + 18; Layout.preferredHeight: 28; radius: 9
                            color: pM.containsMouse ? (modelData.act === 2 ? Qt.rgba(0.92, 0.22, 0.25, 0.85) : Qt.rgba(1, 1, 1, 0.18)) : pillBg
                            Text { id: pTxt; anchors.centerIn: parent; text: modelData.label; color: fg; font.pixelSize: 11; font.weight: Font.Medium }
                            MouseArea {
                                id: pM; anchors.fill: parent; hoverEnabled: true
                                onClicked: {
                                    Shell.hidePopups();
                                    if (modelData.act === 0) SystemBackend.lockScreen();
                                    else if (modelData.act === 3) SystemBackend.logout();
                                    else if (modelData.act === 1) SystemBackend.reboot();
                                    else SystemBackend.poweroff();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
