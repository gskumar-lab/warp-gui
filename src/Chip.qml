import QtQuick
import "Style.js" as Style

/**
 * @brief Tag / filter pill badge for categorization and status display.
 */
Rectangle {
    id: root

    property alias text: label.text
    property bool active: false

    implicitWidth: label.implicitWidth + Style.dp(16)
    implicitHeight: Style.dp(24)
    radius: Math.min(6, (theme ? theme.radius : 0))

    color: active ? (theme ? theme.accent : "#FFD60A") : Qt.rgba(1, 1, 1, 0.08)
    border.width: 1
    border.color: active ? (theme ? theme.accent : "#FFD60A") : (theme ? theme.border : "#45475a")

    Text {
        id: label
        anchors.centerIn: parent
        color: root.active ? (theme ? theme.accentForeground : "#000000") : (theme ? theme.foreground : "#FFFFFF")
        font.pixelSize: Style.fs(11)
        font.weight: root.active ? Font.Bold : Font.Normal
    }
}
