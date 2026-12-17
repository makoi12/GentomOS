import QtQuick 2.15
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#090E1B"

    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property string errorMsg: ""

    Connections {
        target: sddm
        function onLoginFailed() {
            root.errorMsg = "Incorrect password"
            pwInput.text = ""
            pwInput.forceActiveFocus()
        }
        function onLoginSucceeded() {
            root.errorMsg = ""
        }
    }

    // Wallpaper
    Image {
        anchors.fill: parent
        source: config.background ? ("file://" + config.background) : ""
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }

    // Subtle dark vignette for glass contrast
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0.03, 0.05, 0.10, 0.36) }
            GradientStop { position: 0.5; color: Qt.rgba(0.03, 0.05, 0.10, 0.22) }
            GradientStop { position: 1.0; color: Qt.rgba(0.02, 0.03, 0.07, 0.55) }
        }
    }

    // Top macOS 26 Clock & Date (Lock Screen style)
    Column {
        anchors.top: parent.top
        anchors.topMargin: Math.max(48, parent.height * 0.08)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 4

        Text {
            id: dateTxt
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(new Date(), "dddd, d MMMM")
            color: Qt.rgba(1, 1, 1, 0.85)
            font.pixelSize: 20
            font.weight: Font.Medium
        }
        Text {
            id: timeTxt
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(new Date(), "hh:mm")
            color: "#FFFFFF"
            font.pixelSize: 78
            font.bold: true
            Timer {
                interval: 5000; running: true; repeat: true
                onTriggered: {
                    dateTxt.text = Qt.formatDateTime(new Date(), "dddd, d MMMM")
                    timeTxt.text = Qt.formatDateTime(new Date(), "hh:mm")
                }
            }
        }
    }

    // Center Liquid Glass Login Card
    Rectangle {
        id: loginCard
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 46
        width: 340
        height: 290
        radius: 26
        color: Qt.rgba(0.11, 0.12, 0.15, 0.62)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.24)

        // Subtle top specular rim
        Rectangle {
            anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
            anchors.topMargin: 1; anchors.leftMargin: 18; anchors.rightMargin: 18
            height: 1; color: Qt.rgba(1, 1, 1, 0.30)
        }

        Column {
            anchors.centerIn: parent
            width: parent.width - 48
            spacing: 14

            // Avatar circle with GentomOS Logo
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 78; height: 78; radius: 39
                color: Qt.rgba(1, 1, 1, 0.12)
                border.width: 1.5
                border.color: Qt.rgba(1, 1, 1, 0.32)

                Image {
                    anchors.centerIn: parent
                    width: 48; height: 48
                    source: config.logo ? ("file://" + config.logo) : ""
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
            }

            // Username selector pill
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: userTxt.implicitWidth + 28
                height: 28; radius: 14
                color: userM.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"

                Text {
                    id: userTxt
                    anchors.centerIn: parent
                    text: userModel.count > 0 ? (userModel.data(userModel.index(root.userIndex, 0), Qt.UserRole + 1) || userModel.data(userModel.index(root.userIndex, 0), Qt.DisplayRole)) : "gentom"
                    color: "#FFFFFF"
                    font.pixelSize: 16
                    font.bold: true
                }
                MouseArea {
                    id: userM; anchors.fill: parent; hoverEnabled: true
                    onClicked: {
                        if (userModel.count > 1) root.userIndex = (root.userIndex + 1) % userModel.count
                    }
                }
            }

            // Password capsule input
            Rectangle {
                width: parent.width
                height: 38; radius: 19
                color: Qt.rgba(1, 1, 1, 0.15)
                border.width: 1
                border.color: pwInput.activeFocus ? Qt.rgba(0.35, 0.78, 0.98, 0.85) : Qt.rgba(1, 1, 1, 0.22)

                TextInput {
                    id: pwInput
                    anchors.fill: parent
                    anchors.leftMargin: 16; anchors.rightMargin: 42
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    color: "#FFFFFF"
                    font.pixelSize: 14
                    focus: true

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: (userTxt.text === "gentom") ? "Live Mode — Press Enter to sign in" : "Enter password..."
                        color: Qt.rgba(1, 1, 1, 0.48)
                        font.pixelSize: 13
                        visible: pwInput.text.length === 0
                    }

                    Keys.onReturnPressed: doLogin()
                    Keys.onEnterPressed: doLogin()
                }

                // Submit arrow circle
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28; height: 28; radius: 14
                    color: submitM.containsMouse ? "#5AC8FA" : Qt.rgba(1, 1, 1, 0.22)
                    Text {
                        anchors.centerIn: parent
                        text: "→"
                        color: submitM.containsMouse ? "#0B1020" : "#FFFFFF"
                        font.bold: true; font.pixelSize: 14
                    }
                    MouseArea { id: submitM; anchors.fill: parent; hoverEnabled: true; onClicked: doLogin() }
                }
            }

            // Error message
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.errorMsg.length > 0
                text: root.errorMsg
                color: "#FF6961"
                font.pixelSize: 12
            }
        }
    }

    // Bottom Liquid Glass Bar: Session Switcher & Power Controls
    Rectangle {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 28
        anchors.horizontalCenter: parent.horizontalCenter
        width: bottomRow.implicitWidth + 28
        height: 38; radius: 19
        color: Qt.rgba(0.11, 0.12, 0.15, 0.56)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.20)

        Row {
            id: bottomRow
            anchors.centerIn: parent
            spacing: 12

            // Session selector (bounded + elided)
            Rectangle {
                width: Math.min(260, sessTxt.implicitWidth + 24); height: 26; radius: 13; clip: true
                color: sessM.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)
                Text {
                    id: sessTxt; anchors.centerIn: parent
                    width: Math.min(236, implicitWidth); elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
                    text: sessionModel.count > 0 ? sessionModel.data(sessionModel.index(root.sessionIndex, 0), Qt.DisplayRole) : "Plasma (X11)"
                    color: "#FFFFFF"; font.pixelSize: 12; font.weight: Font.Medium
                }
                MouseArea {
                    id: sessM; anchors.fill: parent; hoverEnabled: true
                    onClicked: {
                        if (sessionModel.count > 0) root.sessionIndex = (root.sessionIndex + 1) % sessionModel.count
                    }
                }
            }

            Rectangle { width: 1; height: 18; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.22) }

            // Reboot
            Rectangle {
                width: 68; height: 26; radius: 13
                color: rebM.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
                Text { anchors.centerIn: parent; text: "Restart"; color: Qt.rgba(1, 1, 1, 0.88); font.pixelSize: 12 }
                MouseArea { id: rebM; anchors.fill: parent; hoverEnabled: true; onClicked: sddm.reboot() }
            }

            // Shutdown
            Rectangle {
                width: 68; height: 26; radius: 13
                color: pwrM.containsMouse ? Qt.rgba(1, 0.37, 0.34, 0.35) : "transparent"
                Text { anchors.centerIn: parent; text: "Shut Down"; color: Qt.rgba(1, 1, 1, 0.88); font.pixelSize: 12 }
                MouseArea { id: pwrM; anchors.fill: parent; hoverEnabled: true; onClicked: sddm.powerOff() }
            }
        }
    }

    function doLogin() {
        var uname = "gentom"
        if (userModel.count > 0) {
            var idx = userModel.index(root.userIndex, 0)
            uname = userModel.data(idx, Qt.UserRole + 1) || userModel.data(idx, Qt.DisplayRole)
        }
        sddm.login(uname, pwInput.text, root.sessionIndex)
    }
}
