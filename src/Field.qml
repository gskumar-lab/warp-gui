import QtQuick
import QtQuick.Controls.Basic
import "Style.js" as Style

// Text field with standard frame, hover cursor, and active focus highlight.
TextField {
    id: control

    implicitHeight: Style.dp(38)
    color: theme.foreground
    placeholderTextColor: theme.muted
    selectionColor: theme.accent
    selectedTextColor: theme.accentForeground
    font.pixelSize: Style.fs(14)
    leftPadding: 12
    rightPadding: 12
    selectByMouse: true

    HoverHandler {
        cursorShape: Qt.IBeamCursor
    }

    background: Rectangle {
        color: Qt.rgba(1, 1, 1, 0.04)
        radius: Math.min(4, theme.radius)
        border.width: control.activeFocus ? 2 : 1
        border.color: control.activeFocus ? theme.accent
                                          : Qt.rgba(theme.foreground.r, theme.foreground.g,
                                                    theme.foreground.b, 0.18)
    }
}
