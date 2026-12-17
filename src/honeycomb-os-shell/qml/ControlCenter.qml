import QtQuick
import QtQuick.Layouts

Item {
    property color fg: SystemBackend.darkMode ? "#FFFFFF" : "#0F172A"
    property color subFg: SystemBackend.darkMode ? Qt.rgba(0.86, 0.91, 0.98, 0.82) : Qt.rgba(0.08, 0.12, 0.20, 0.72)
    property color cardBg: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)
    property color cardBorder: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(0, 0, 0, 0.10)

    component GlassPillButton: Rectangle {
        property string label: ""
        property bool active: false
        signal clicked()
        height: 30; radius: 15
        color: active ? SystemBackend.accentColor : (btnM.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : cardBg)
        border.width: 1; border.color: active ? "transparent" : cardBorder
        Text {
            anchors.centerIn: parent; text: parent.label
            color: parent.active ? "#090E18" : fg
            font.pixelSize: 12; font.weight: Font.DemiBold
        }
        MouseArea { id: btnM; anchors.fill: parent; hoverEnabled: true; onClicked: parent.clicked() }
    }

    component CapsuleSlider: Rectangle {
        property real from: 0
        property real to: 100
        property real value: 50
        signal moved(real newVal)

        height: 24; radius: 12
        color: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10)
        border.width: 1; border.color: cardBorder
        clip: true

        property real norm: Math.max(0.0, Math.min(1.0, (value - from) / Math.max(0.0001, to - from)))

        Rectangle {
            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
            width: Math.max(height, parent.width * parent.norm)
            Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }
            radius: parent.radius
            color: SystemBackend.darkMode ? SystemBackend.accentColor : "#FFFFFF"
        }

        MouseArea {
            anchors.fill: parent
            function updatePos(mx) {
                var ratio = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)));
                parent.moved(parent.from + ratio * (parent.to - parent.from));
            }
            onPressed: (mouse) => updatePos(mouse.x)
            onPositionChanged: (mouse) => { if (pressed) updatePos(mouse.x); }
        }
    }

    LiquidGlass {
        id: ccCard
        anchors.fill: parent; glassRadius: 24; extraOpacity: 0.22
        transform: Translate { id: ccSlide; y: 0 }
        opacity: visible ? 1.0 : 0.0
        scale: visible ? 1.0 : 0.96
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
        onVisibleChanged: {
            if (visible) { ccSlide.y = -12; ccAnim.restart(); }
        }
        NumberAnimation { id: ccAnim; target: ccSlide; property: "y"; from: -12; to: 0; duration: 210; easing.type: Easing.OutCubic }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 14; spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                Image {
                    Layout.preferredWidth: 18; Layout.preferredHeight: 18
                    Layout.maximumWidth: 18; Layout.maximumHeight: 18
                    sourceSize.width: 36; sourceSize.height: 36
                    source: "qrc:/assets/gentomos-logo.png"
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
                Text { text: "Quick Settings"; color: fg; font.bold: true; font.pixelSize: 14 }
                Item { Layout.fillWidth: true }
                Text {
                    text: "GentomOS 0.21"
                    color: subFg
                    font.pixelSize: 11
                }
            }

            // Ubuntu-style Quick Settings Grid (2 rows x 3 cols) with REAL Fluent-dark icons
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: [
                        { title: "Wi-Fi", sub: SystemBackend.wifiEnabled ? SystemBackend.networkName : "Off", icon: "network-wireless-symbolic", on: SystemBackend.wifiEnabled, act: 0 },
                        { title: "Bluetooth", sub: SystemBackend.bluetoothEnabled ? "On" : "Off", icon: "bluetooth-active-symbolic", on: SystemBackend.bluetoothEnabled, act: 1 },
                        { title: "Focus", sub: NotificationModel.doNotDisturb ? "DND" : "Normal", icon: "notifications-disabled-symbolic", on: NotificationModel.doNotDisturb, act: 2 },
                        { title: SystemBackend.darkMode ? "Dark Mode" : "Light Mode", sub: "Appearance", icon: SystemBackend.darkMode ? "weather-clear-night-symbolic" : "weather-clear-symbolic", on: SystemBackend.darkMode, act: 3 },
                        { title: "Task Mgr", sub: SystemBackend.cpuPercent + "% CPU", icon: "utilities-system-monitor", on: false, act: 4 },
                        { title: "Settings", sub: "System", icon: "preferences-system", on: false, act: 5 }
                    ]
                    delegate: Rectangle {
                        id: tileCard
                        Layout.fillWidth: true
                        Layout.preferredHeight: 66
                        radius: 16
                        clip: true
                        color: modelData.on
                            ? Qt.rgba(Qt.color(SystemBackend.accentColor).r, Qt.color(SystemBackend.accentColor).g, Qt.color(SystemBackend.accentColor).b, 0.28)
                            : cardBg
                        border.width: 1
                        border.color: modelData.on ? SystemBackend.accentColor : cardBorder
                        scale: tileM.containsMouse ? 1.035 : 1.0
                        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 160 } }

                        Column {
                            anchors.centerIn: parent
                            spacing: 3
                            Image {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 22; height: 22
                                source: "image://icon/" + modelData.icon
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.title
                                color: fg; font.bold: true; font.pixelSize: 11
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.sub
                                color: subFg; font.pixelSize: 10
                                elide: Text.ElideRight
                                width: Math.max(46, tileCard.width - 12)
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }

                        MouseArea {
                            id: tileM
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                if (modelData.act === 0) SystemBackend.toggleWifi();
                                else if (modelData.act === 1) SystemBackend.toggleBluetooth();
                                else if (modelData.act === 2) NotificationModel.doNotDisturb = !NotificationModel.doNotDisturb;
                                else if (modelData.act === 3) SystemBackend.darkMode = !SystemBackend.darkMode;
                                else if (modelData.act === 4) { AppModel.launch("xfce4-taskmanager || plasma-systemmonitor || kitty -e htop"); Shell.hidePopups(); }
                                else if (modelData.act === 5) { AppModel.launch("gentom-settings || systemsettings"); Shell.hidePopups(); }
                            }
                        }
                    }
                }
            }

            // Sound Card
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 62; radius: 16
                color: cardBg; border.width: 1; border.color: cardBorder
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6
                    RowLayout {
                        Image { Layout.preferredWidth: 16; Layout.preferredHeight: 16; sourceSize.width: 32; sourceSize.height: 32; source: "image://icon/" + (SystemBackend.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"); fillMode: Image.PreserveAspectFit }
                        Text { text: "Volume (" + SystemBackend.volume + "%)"; color: fg; font.pixelSize: 12; font.weight: Font.DemiBold }
                        Item { Layout.fillWidth: true }
                        GlassPillButton {
                            width: 68; height: 22; radius: 11
                            label: SystemBackend.muted ? "Muted" : "Mute"
                            active: SystemBackend.muted
                            onClicked: SystemBackend.toggleMute()
                        }
                    }
                    CapsuleSlider {
                        Layout.fillWidth: true; from: 0; to: 100; value: SystemBackend.volume
                        onMoved: (v) => SystemBackend.setVolume(Math.round(v))
                    }
                }
            }

            // Brightness Card
            Rectangle {
                visible: SystemBackend.hasBacklight
                Layout.fillWidth: true; Layout.preferredHeight: 58; radius: 16
                color: cardBg; border.width: 1; border.color: cardBorder
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6
                    RowLayout {
                        Image { Layout.preferredWidth: 16; Layout.preferredHeight: 16; sourceSize.width: 32; sourceSize.height: 32; source: "image://icon/display-brightness-symbolic"; fillMode: Image.PreserveAspectFit }
                        Text { text: "Brightness (" + SystemBackend.brightness + "%)"; color: fg; font.pixelSize: 12; font.weight: Font.DemiBold }
                    }
                    CapsuleSlider {
                        Layout.fillWidth: true; from: 5; to: 100; value: SystemBackend.brightness
                        onMoved: (v) => SystemBackend.setBrightness(Math.round(v))
                    }
                }
            }

            // System Stats + Appearance Card
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 146; radius: 16
                color: cardBg; border.width: 1; border.color: cardBorder
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 7
                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Text { text: "CPU " + SystemBackend.cpuPercent + "%"; color: fg; font.pixelSize: 11; font.weight: Font.Medium }
                        Text { text: "•"; color: subFg; font.pixelSize: 11 }
                        Text { text: "RAM " + SystemBackend.memPercent + "%"; color: fg; font.pixelSize: 11; font.weight: Font.Medium }
                        Item { Layout.fillWidth: true }
                        GlassPillButton {
                            width: 82; height: 22; radius: 11
                            label: "Honeycomb"
                            active: SystemBackend.showHoneycombGrid
                            onClicked: SystemBackend.showHoneycombGrid = !SystemBackend.showHoneycombGrid
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Text { text: "Glass"; color: fg; font.pixelSize: 11; Layout.preferredWidth: 44 }
                        CapsuleSlider {
                            Layout.fillWidth: true; height: 18; radius: 9
                            from: 0.25; to: 0.85; value: SystemBackend.glassOpacity
                            onMoved: (v) => SystemBackend.glassOpacity = v
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Text { text: "Dock"; color: fg; font.pixelSize: 11; Layout.preferredWidth: 44 }
                        CapsuleSlider {
                            Layout.fillWidth: true; height: 18; radius: 9
                            from: 36; to: 56; value: SystemBackend.dockIconSize
                            onMoved: (v) => SystemBackend.dockIconSize = Math.round(v)
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Text { text: "Accent"; color: fg; font.pixelSize: 11 }
                        Item { Layout.fillWidth: true }
                        Repeater {
                            model: ["#FF7A1A", "#5AC8FA", "#0A84FF", "#30D158", "#BF5AF2"]
                            delegate: Rectangle {
                                width: 18; height: 18; radius: 9; color: modelData
                                border.width: SystemBackend.accentColor === modelData ? 2 : 0; border.color: "#FFFFFF"
                                MouseArea { anchors.fill: parent; onClicked: SystemBackend.accentColor = modelData }
                            }
                        }
                    }
                }
            }

            // Wallpapers strip
            ListView {
                visible: SystemBackend.availableWallpapers.length > 0
                Layout.fillWidth: true; Layout.preferredHeight: 42; orientation: ListView.Horizontal; spacing: 8; clip: true
                model: SystemBackend.availableWallpapers
                delegate: Rectangle {
                    width: 64; height: 40; radius: 9; clip: true
                    border.width: SystemBackend.wallpaperPath === modelData ? 2 : 1
                    border.color: SystemBackend.wallpaperPath === modelData ? SystemBackend.accentColor : cardBorder
                    Image { anchors.fill: parent; source: "file://" + modelData; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    MouseArea { anchors.fill: parent; onClicked: SystemBackend.wallpaperPath = modelData }
                }
            }

            Item { Layout.fillHeight: true }

            // Power Actions with crisp labels
            RowLayout {
                Layout.fillWidth: true; spacing: 6
                GlassPillButton { Layout.fillWidth: true; label: "Lock"; onClicked: SystemBackend.lockScreen() }
                GlassPillButton { Layout.fillWidth: true; label: "Log Out"; onClicked: SystemBackend.logout() }
                GlassPillButton { Layout.fillWidth: true; label: "Restart"; onClicked: SystemBackend.reboot() }
                GlassPillButton { Layout.fillWidth: true; label: "Power Off"; onClicked: SystemBackend.poweroff() }
            }
        }
    }
}
