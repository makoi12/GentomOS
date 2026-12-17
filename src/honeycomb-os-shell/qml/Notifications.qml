import QtQuick
import QtQuick.Layouts

Item {
    property color fg: SystemBackend.darkMode ? "#E5E5E5" : "#111622"

    Column {
        anchors.fill: parent
        spacing: 8

        Repeater {
            model: NotificationModel
            delegate: LiquidGlass {
                visible: toastVisible
                width: 344
                height: visible ? 78 : 0
                glassRadius: 20
                extraOpacity: 0.22

                RowLayout {
                    anchors.fill: parent; anchors.margins: 12; spacing: 10
                    Rectangle {
                        width: 34; height: 34; radius: 8; color: "transparent"; clip: true
                        Image { anchors.fill: parent; source: "image://icon/" + notifIcon; fillMode: Image.PreserveAspectFit }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 2
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: notifSummary; color: fg; font.bold: true; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: notifTime; color: Qt.rgba(fg.r, fg.g, fg.b, 0.55); font.pixelSize: 10 }
                        }
                        Text { text: notifBody; color: Qt.rgba(fg.r, fg.g, fg.b, 0.80); font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: NotificationModel.dismissToast(notifId)
                }
            }
        }
    }
}
