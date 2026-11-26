import QtQuick
import QtQuick.Controls
import "Style.js" as Style

/**
 * @brief Secondary / quiet button for non-primary actions.
 *
 * Subtle hover and press tint, clean border when active, and muted disabled state.
 */
Button {
    id: control

    property bool danger: false
    property bool active: false

    flat: true
    implicitHeight: Style.dp(36)
    leftPadding: Style.dp(14)
    rightPadding: Style.dp(14)
    font.pixelSize: Style.fs(14)

    contentItem: Text {
        text: control.text
        color: !control.enabled ? (theme ? theme.muted : "#8E8E93")
             : control.danger ? (theme ? theme.red : "#FF453A")
             : control.active ? (theme ? theme.accent : "#FFD60A")
             : (theme ? theme.foreground : "#FFFFFF")
        font: control.font
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: Math.min(4, (theme ? theme.radius : 0))
        color: control.pressed ? Qt.rgba(1, 1, 1, 0.12)
             : control.hovered ? Qt.rgba(1, 1, 1, 0.06)
             : "transparent"
        border.width: control.active ? 1 : 0
        border.color: theme ? theme.accent : "#FFD60A"

        Behavior on color {
            ColorAnimation { duration: 100 }
        }
    }
}
