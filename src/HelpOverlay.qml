import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Style.js" as Style

// Keyboard shortcuts cheat sheet modal.
Rectangle {
    id: overlay

    property alias overlayVisible: overlay.visible
    signal dismissed()

    z: 90
    visible: false
    color: Qt.rgba(0, 0, 0, 0.72)

    property var shortcuts: [
        ["Space", qsTr("Toggle WARP connection")],
        ["C", qsTr("Connect to tunnel")],
        ["D", qsTr("Disconnect tunnel")],
        ["R", qsTr("Refresh daemon status")],
        ["?", qsTr("Show / hide this help")],
        ["Ctrl + / Ctrl −", qsTr("Change text size")],
        ["Ctrl 0", qsTr("Reset text size")],
        ["Tab / Shift+Tab", qsTr("Navigate controls")],
        ["Q", qsTr("Quit / Close to tray")],
        ["Esc", qsTr("Close active dialog")]
    ]

    MouseArea {
        anchors.fill: parent
        onClicked: {
            overlay.visible = false
            overlay.dismissed()
        }
    }

    Rectangle {
        id: panel
        width: Math.min(Style.dp(660), overlay.width - Style.dp(40))
        height: Math.min(layout.implicitHeight + Style.dp(48), overlay.height - Style.dp(40))
        anchors.centerIn: parent
        color: theme.panel
        radius: Math.min(8, theme.radius)
        border.width: 1
        border.color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.4)

        MouseArea { anchors.fill: parent }

        ScrollView {
            id: helpScroll
            anchors.fill: parent
            anchors.margins: Style.dp(24)
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            ColumnLayout {
                id: layout
                width: helpScroll.availableWidth
                spacing: Style.dp(16)

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: qsTr("Keyboard shortcuts")
                        color: theme.foreground
                        font.pixelSize: Style.fs(20)
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    Text {
                        text: qsTr("Press ? or Esc to close")
                        color: theme.muted
                        font.pixelSize: Style.fs(12)
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: overlay.width / (settings ? settings.textScale : 1.0) >= 600 ? 2 : 1
                    columnSpacing: Style.dp(24)
                    rowSpacing: Style.dp(10)

                    Repeater {
                        model: overlay.shortcuts
                        delegate: RowLayout {
                            spacing: Style.dp(10)
                            Rectangle {
                                implicitWidth: Math.max(Style.dp(52), keyText.implicitWidth + Style.dp(16))
                                implicitHeight: Style.dp(24)
                                radius: Math.min(4, theme.radius)
                                color: Qt.rgba(theme.foreground.r, theme.foreground.g,
                                               theme.foreground.b, 0.07)
                                border.width: 1
                                border.color: Qt.rgba(theme.foreground.r, theme.foreground.g,
                                                      theme.foreground.b, 0.16)
                                Text {
                                    id: keyText
                                    anchors.centerIn: parent
                                    text: modelData[0]
                                    color: theme.accent
                                    font.pixelSize: Style.fs(12)
                                    font.bold: true
                                    font.family: "monospace"
                                }
                            }
                            Text {
                                text: modelData[1]
                                color: theme.foreground
                                font.pixelSize: Style.fs(13)
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.12)
                }

                Text {
                    text: qsTr("Warpman manages the Cloudflare WARP daemon (warp-svc) and network routing.")
                    color: theme.muted
                    font.pixelSize: Style.fs(12)
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
            }
        }
    }
}
