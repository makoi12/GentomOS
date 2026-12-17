import QtQuick

Rectangle {
    id: glass
    property real glassRadius: 20
    property real extraOpacity: 0.0
    property color baseDark: "#090D16"
    property color baseLight: "#F4F7FC"

    radius: glassRadius
    clip: true

    gradient: Gradient {
        GradientStop {
            position: 0.0
            color: SystemBackend.darkMode
                ? Qt.rgba(baseDark.r, baseDark.g, baseDark.b, Math.min(0.90, Math.max(0.58, SystemBackend.glassOpacity + extraOpacity)))
                : Qt.rgba(baseLight.r, baseLight.g, baseLight.b, Math.min(0.92, Math.max(0.68, SystemBackend.glassOpacity + extraOpacity + 0.10)))
        }
        GradientStop {
            position: 1.0
            color: SystemBackend.darkMode
                ? Qt.rgba(baseDark.r, baseDark.g, baseDark.b, Math.min(0.94, Math.max(0.64, SystemBackend.glassOpacity + extraOpacity + 0.06)))
                : Qt.rgba(baseLight.r - 0.02, baseLight.g - 0.01, baseLight.b, Math.min(0.95, Math.max(0.72, SystemBackend.glassOpacity + extraOpacity + 0.14)))
        }
    }

    border.width: 1
    border.color: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0.10, 0.15, 0.25, 0.16)

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: glass.glassRadius * 0.65
        anchors.rightMargin: glass.glassRadius * 0.65
        height: 1
        color: SystemBackend.darkMode ? Qt.rgba(1, 1, 1, 0.26) : Qt.rgba(1, 1, 1, 0.85)
    }
}
