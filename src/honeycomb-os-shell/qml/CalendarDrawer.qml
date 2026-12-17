import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    property color fg: SystemBackend.darkMode ? "#F5F8FF" : "#111622"
    property color subFg: SystemBackend.darkMode ? Qt.rgba(0.88, 0.92, 1.0, 0.78) : Qt.rgba(0.08, 0.10, 0.16, 0.72)
    property color cardBg: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06)

    LiquidGlass {
        anchors.fill: parent; glassRadius: 22; extraOpacity: 0.16
        transform: Translate { id: calSlide; y: 0 }
        opacity: visible ? 1.0 : 0.0
        scale: visible ? 1.0 : 0.96
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        onVisibleChanged: {
            if (visible) { calSlide.y = -10; calAnim.restart(); }
        }
        NumberAnimation { id: calAnim; target: calSlide; property: "y"; from: -10; to: 0; duration: 200; easing.type: Easing.OutCubic }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 14; spacing: 8

            Text {
                text: Qt.formatDateTime(new Date(), "dddd, dd MMMM yyyy")
                color: fg; font.bold: true; font.pixelSize: 13
                Layout.alignment: Qt.AlignHCenter
            }

            DayOfWeekRow {
                Layout.fillWidth: true
                locale: monthGrid.locale
                delegate: Text {
                    text: model.shortName
                    color: subFg
                    font.pixelSize: 11
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            MonthGrid {
                id: monthGrid; Layout.fillWidth: true; Layout.preferredHeight: 175
                delegate: Rectangle {
                    radius: 8; color: model.today ? SystemBackend.accentColor : "transparent"
                    Text {
                        anchors.centerIn: parent; text: model.day; font.pixelSize: 11; font.bold: model.today
                        color: model.today ? "#0B1020" : (model.month === monthGrid.month ? fg : Qt.rgba(fg.r, fg.g, fg.b, 0.35))
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1, 1, 1, 0.16) }

            RowLayout {
                Layout.fillWidth: true
                Text { text: "Notifications (" + NotificationModel.totalCount + ")"; color: fg; font.bold: true; font.pixelSize: 12 }
                Item { Layout.fillWidth: true }
                Rectangle {
                    visible: NotificationModel.totalCount > 0
                    width: 68; height: 24; radius: 12; color: cardBg
                    Text { anchors.centerIn: parent; text: "Clear All"; color: fg; font.pixelSize: 11 }
                    MouseArea { anchors.fill: parent; onClicked: NotificationModel.clearAll() }
                }
            }

            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 6
                model: NotificationModel
                delegate: Rectangle {
                    width: ListView.view.width; height: 52; radius: 14
                    color: cardBg; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.15)
                    RowLayout {
                        anchors.fill: parent; anchors.margins: 8; spacing: 8
                        Image { width: 26; height: 26; source: "image://icon/" + notifIcon }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text { text: notifSummary + "  (" + notifTime + ")"; color: fg; font.bold: true; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: notifBody; color: subFg; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true }
                        }
                        Rectangle {
                            width: 22; height: 22; radius: 11; color: Qt.rgba(1, 1, 1, 0.10)
                            Text { anchors.centerIn: parent; text: "×"; color: fg; font.pixelSize: 12 }
                            MouseArea { anchors.fill: parent; onClicked: NotificationModel.removeNotification(notifId) }
                        }
                    }
                }
            }
        }
    }
}
