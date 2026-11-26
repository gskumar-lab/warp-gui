import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Style.js" as Style

/**
 * @brief Bottom slide-up notification and toast banner with countdown progress.
 */
Item {
    id: root

    property string message: ""
    property bool bannerVisible: false

    function show(msg, durationMs) {
        message = msg
        bannerVisible = true
        toastTimer.interval = durationMs || 3000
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
        height: Style.dp(50)
        color: theme ? theme.cardBackground : "#1e1e28"
        border.color: theme ? theme.border : "#45475a"
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.padLG()
            anchors.rightMargin: Style.padBase()
            spacing: Style.padMD()

            Text {
                text: "✨"
                font.pixelSize: Style.fs(16)
            }

            Text {
                Layout.fillWidth: true
                text: root.message
                color: theme ? theme.foreground : "#FFFFFF"
                font.pixelSize: Style.fs(13)
                elide: Text.ElideRight
            }

            FlatButton {
                text: qsTr("Dismiss")
                onClicked: root.hide()
            }
        }
    }
}
