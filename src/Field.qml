import QtQuick
import QtQuick.Controls.Basic
import "Style.js" as Style

/**
 * @brief Text input field with Omarchy styling.
 *
 * Uses the Basic style to keep the placeholder inside the field without floating,
 * accented border highlight when focused, and full theme integration.
 */
TextField {
    id: control

    implicitHeight: Style.dp(38)
    color: theme ? theme.foreground : "#FFFFFF"
    placeholderTextColor: theme ? theme.muted : "#8E8E93"
    selectionColor: theme ? theme.selection : "#45475a"
    selectedTextColor: theme ? theme.foreground : "#FFFFFF"
    font.pixelSize: Style.fs(14)
    leftPadding: Style.dp(12)
    rightPadding: Style.dp(12)
    selectByMouse: true

    background: Rectangle {
        color: Qt.rgba(1, 1, 1, 0.04)
        radius: Math.min(4, (theme ? theme.radius : 0))
        border.width: 1
        border.color: control.activeFocus ? (theme ? theme.accent : "#FFD60A") : (theme ? theme.border : "#45475a")

        Behavior on border.color {
            ColorAnimation { duration: 120 }
        }
    }
}
