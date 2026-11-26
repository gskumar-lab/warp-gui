import QtQuick
import QtQuick.Controls
import "Style.js" as Style

// Primary filled action button with high-contrast label and focus indicators.
Button {
    id: control

    property bool danger: false

    implicitHeight: Style.dp(36)
    leftPadding: 18
    rightPadding: 18
    font.pixelSize: Style.fs(14)
    font.bold: true

    HoverHandler {
        cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    contentItem: Text {
        text: control.text
        color: control.danger ? "#ffffff" : theme.accentForeground
        font: control.font
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: Math.min(4, theme.radius)
        color: control.danger ? theme.red : theme.accent
        opacity: control.enabled ? (control.pressed ? 0.78 : control.hovered ? 0.90 : 1.0) : 0.40
        border.width: control.visualFocus ? 2 : 0
        border.color: theme.foreground
    }
}
