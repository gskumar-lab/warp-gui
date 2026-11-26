import QtQuick
import QtQuick.Controls
import "Style.js" as Style

// Segmented choice button for toggle selections with focus ring.
Button {
    id: control

    property bool active: false

    implicitHeight: Style.dp(34)
    leftPadding: 16
    rightPadding: 16
    font.pixelSize: Style.fs(13)
    font.bold: control.active

    HoverHandler {
        cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    contentItem: Text {
        text: control.text
        color: !control.enabled ? theme.muted
             : (control.active ? theme.accentForeground : theme.foreground)
        font: control.font
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: Math.min(4, theme.radius)
        color: control.active ? theme.accent
             : control.hovered ? Qt.rgba(1, 1, 1, 0.07)
             : "transparent"
        opacity: control.enabled ? 1.0 : 0.45
        border.width: control.visualFocus ? 2 : (control.active ? 0 : 1)
        border.color: control.visualFocus ? theme.foreground
                    : Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.18)
    }
}
