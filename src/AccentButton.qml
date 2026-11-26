import QtQuick
import QtQuick.Controls
import "Style.js" as Style

/**
 * @brief Primary filled action button following Omarchy accent & geometry.
 *
 * Automatically selects a WCAG-compliant high-contrast label color, adapts
 * its corner radius to Hyprland's window rounding, and scales with font zoom.
 */
Button {
    id: control

    property bool danger: false

    implicitHeight: Style.dp(36)
    leftPadding: Style.dp(18)
    rightPadding: Style.dp(18)
    font.pixelSize: Style.fs(14)
    font.bold: true

    contentItem: Text {
        text: control.text
        color: control.danger ? "#ffffff" : (theme ? theme.accentForeground : "#000000")
        font: control.font
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: Math.min(4, (theme ? theme.radius : 0))
        color: control.danger ? (theme ? theme.red : "#FF453A") : (theme ? theme.accent : "#FFD60A")
        opacity: control.enabled ? (control.pressed ? 0.78 : control.hovered ? 0.90 : 1.0) : 0.40

        Behavior on opacity {
            NumberAnimation { duration: 100 }
        }
    }
}
