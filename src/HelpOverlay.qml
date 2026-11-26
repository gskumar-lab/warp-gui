import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "Style.js" as Style

/**
 * @brief Modal keyboard shortcuts cheat-sheet overlay for Warpman.
 *
 * Triggered by "?", dismissed by Escape, "?" or clicking the backdrop.
 * Scrollable so that it never clips at high UI zoom levels.
 */
Item {
    id: root
    Material.roundedScale: (theme && theme.radius !== undefined) ? theme.radius : 0

    property bool overlayVisible: false
    signal dismissed()

    visible: overlayVisible || fadeAnim.running
    focus: true

    Keys.enabled: root.overlayVisible
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape || event.text === "?") {
            root.dismissed()
            event.accepted = true
        }
    }

    onOverlayVisibleChanged: {
        if (overlayVisible)
            root.forceActiveFocus()
    }

    // Semi-transparent backdrop
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.overlayVisible ? 0.72 : 0.0

        Behavior on opacity {
            NumberAnimation { duration: 180 }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.dismissed()
        }
    }

    opacity: overlayVisible ? 1.0 : 0.0
    Behavior on opacity {
        NumberAnimation {
            id: fadeAnim
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    // Centered Card with ScrollView for Zoom Resilience
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(Style.dp(600), parent.width - Style.dp(32))
        height: Math.min(cardCol.implicitHeight + Style.padXL() * 2, parent.height - Style.dp(32))
        color: theme ? theme.cardBackground : "#1e1e28"
        radius: Math.min(10, (theme ? theme.radius : 0))
        border.color: theme ? theme.border : "#45475a"
        border.width: 1

        ScrollView {
            id: scroll
            anchors.fill: parent
            anchors.margins: Style.padXL()
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            ColumnLayout {
                id: cardCol
                width: scroll.availableWidth
                spacing: Style.padBase()

                // Header
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: qsTr("⌨  Keyboard Shortcuts")
                        color: theme ? theme.foreground : "#FFFFFF"
                        font.pixelSize: Style.fs(18)
                        font.weight: Font.Bold
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                    }

                    ToolButton {
                        Layout.alignment: Qt.AlignVCenter
                        text: "✕"
                        Material.theme: (theme && theme.isDark) ? Material.Dark : Material.Light
                        onClicked: root.dismissed()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: theme ? theme.border : "#45475a"
                }

                // Shortcuts Grid
                GridLayout {
                    Layout.fillWidth: true
                    columns: (parent.width > Style.dp(400)) ? 2 : 1
                    rowSpacing: Style.padSM()
                    columnSpacing: Style.padXL()

                    Repeater {
                        model: [
                            { key: "Space", desc: qsTr("Toggle WARP connection") },
                            { key: "C", desc: qsTr("Connect to tunnel") },
                            { key: "D", desc: qsTr("Disconnect tunnel") },
                            { key: "R", desc: qsTr("Refresh daemon status") },
                            { key: "?", desc: qsTr("Toggle this cheat sheet") },
                            { key: "Q", desc: qsTr("Close / Quit Warpman") },
                            { key: "Ctrl +", desc: qsTr("Increase UI zoom") },
                            { key: "Ctrl -", desc: qsTr("Decrease UI zoom") },
                            { key: "Ctrl 0", desc: qsTr("Reset UI zoom (100%)") },
                            { key: "Esc", desc: qsTr("Dismiss active dialog") }
                        ]

                        delegate: RowLayout {
                            Layout.fillWidth: true
                            spacing: Style.padMD()

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: Math.max(Style.dp(36), keyText.implicitWidth + Style.dp(16))
                                implicitHeight: Style.dp(26)
                                radius: Math.min(4, (theme ? theme.radius : 0))
                                color: theme ? theme.darkerBackground : "#0c0c10"
                                border.color: theme ? theme.border : "#45475a"
                                border.width: 1

                                Text {
                                    id: keyText
                                    anchors.centerIn: parent
                                    text: modelData.key
                                    color: theme ? theme.accent : "#FFD60A"
                                    font.pixelSize: Style.fs(12)
                                    font.weight: Font.DemiBold
                                }
                            }

                            Text {
                                text: modelData.desc
                                color: theme ? theme.foreground : "#FFFFFF"
                                font.pixelSize: Style.fs(13)
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                Item { Layout.preferredHeight: Style.padXS() }

                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    FlatButton {
                        text: qsTr("Close")
                        onClicked: root.dismissed()
                    }
                }
            }
        }
    }
}
