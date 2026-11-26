import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Style.js" as Style

// Every shortcut in one place (following ledger-app HelpOverlay).
Rectangle {
    id: overlay

    property alias overlayVisible: overlay.visible
    signal dismissed()

    visible: false
    color: Qt.rgba(0, 0, 0, 0.72)

    property var shortcuts: [
        ["Space", qsTr("Toggle WARP connection")],
        ["C", qsTr("Connect to tunnel")],
        ["D", qsTr("Disconnect tunnel")],
        ["R", qsTr("Refresh daemon status")],
        ["?", qsTr("Show this help")],
        ["Ctrl + / Ctrl −", qsTr("Change text size")],
        ["Ctrl 0", qsTr("Reset text size")],
        ["Q", qsTr("Quit / Close")],
        ["Esc", qsTr("Close or clear")]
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
        width: Math.min(Style.dp(640), overlay.width - 60)
        anchors.centerIn: parent
        implicitHeight: layout.implicitHeight + Style.dp(48)
        color: theme.panel
        radius: Math.min(8, theme.radius)
        border.width: 1
        border.color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.4)

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: layout
            anchors.fill: parent
            anchors.margins: Style.dp(24)
            spacing: 18

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: qsTr("Keyboard shortcuts")
                    color: theme.foreground
                    font.pixelSize: Style.fs(22)
                    font.bold: true
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
                Text {
                    text: qsTr("Press ? or Esc to close")
                    color: theme.muted
                    font.pixelSize: Style.fs(13)
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: overlay.width / (settings ? settings.textScale : 1.0) >= 600 ? 2 : 1
                columnSpacing: 24
                rowSpacing: 11

                Repeater {
                    model: overlay.shortcuts
                    delegate: RowLayout {
                        spacing: 10
                        Rectangle {
                            implicitWidth: Math.max(52, keyText.implicitWidth + 16)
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
