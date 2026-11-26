import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Style.js" as Style

// Floating notification toast with countdown pause on hover.
Item {
    id: root

    property string message: ""
    property bool bannerVisible: false

    z: 100

    function show(msg, durationMs) {
        message = msg
        bannerVisible = true
        toastTimer.interval = durationMs || 3200
        toastTimer.restart()
    }

    function hide() {
        bannerVisible = false
        toastTimer.stop()
    }

    Timer {
        id: toastTimer
        onTriggered: root.bannerVisible = false
    }

    height: bannerVisible ? contentRect.height : 0
    Behavior on height {
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    Rectangle {
        id: contentRect
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: Style.dp(44)
        radius: Math.min(6, theme.radius)
        color: theme.panel
        border.color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.40)
        border.width: 1

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    toastTimer.stop()
                } else if (root.bannerVisible) {
                    toastTimer.interval = 1500
                    toastTimer.restart()
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.dp(16)
            anchors.rightMargin: Style.dp(16)
            spacing: Style.dp(10)

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: root.message
                color: theme.foreground
                font.pixelSize: Style.fs(13)
                elide: Text.ElideRight
            }

            FlatButton {
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: Style.dp(26)
                text: qsTr("Dismiss")
                onClicked: root.hide()
            }
        }
    }
}
