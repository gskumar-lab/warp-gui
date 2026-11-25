import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: window
    width: 740
    height: 600
    minimumWidth: 620
    minimumHeight: 500
    visible: true
    title: qsTr("Cloudflare WARP Manager")
    color: "#111215"

    Material.theme: Material.Dark
    Material.accent: theme.accent
    Material.roundedScale: theme.radius

    // Keyboard Shortcuts
    Shortcut { sequence: "Space"; context: Qt.ApplicationShortcut; onActivated: backend.toggleWarp() }
    Shortcut { sequence: "Q"; context: Qt.ApplicationShortcut; onActivated: Qt.quit() }
    Shortcut { sequence: "?"; context: Qt.ApplicationShortcut; onActivated: helpOverlay.visible = !helpOverlay.visible }
    Shortcut { sequence: "R"; context: Qt.ApplicationShortcut; onActivated: backend.refreshStatus() }
    Shortcut { sequence: "C"; context: Qt.ApplicationShortcut; onActivated: backend.connectWarp() }
    Shortcut { sequence: "D"; context: Qt.ApplicationShortcut; onActivated: backend.disconnectWarp() }
    Shortcut { sequence: "Escape"; context: Qt.ApplicationShortcut; onActivated: { if (helpOverlay.visible) helpOverlay.visible = false } }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 18

        // Top Navigation & Title Bar
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: "⚡ " + qsTr("Cloudflare WARP Manager")
                font.pixelSize: 22
                font.bold: true
                color: "#FFFFFF"
                Layout.fillWidth: true
            }

            Button {
                text: "↻ R"
                ToolTip.visible: hovered
                ToolTip.text: qsTr("R - Refresh Status")
                onClicked: backend.refreshStatus()
            }

            Button {
                text: "? Help"
                ToolTip.visible: hovered
                ToolTip.text: qsTr("? - Toggle Help")
                onClicked: helpOverlay.visible = !helpOverlay.visible
            }
        }

        // Status Card
        Rectangle {
            Layout.fillWidth: true
            height: 72
            radius: Math.max(6, theme.radius)
            color: "#1A1C23"
            border.color: backend.isConnected ? "#34C759" : (backend.isServiceActive ? "#FF9F0A" : "#FF453A")
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                spacing: 16

                Rectangle {
                    width: 14
                    height: 14
                    radius: 7
                    color: backend.isConnected ? "#34C759" : (backend.isServiceActive ? "#FF9F0A" : "#FF453A")
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: backend.isConnected ? qsTr("Connected") : (backend.isServiceActive ? qsTr("Disconnected") : qsTr("Service Stopped"))
                        font.pixelSize: 16
                        font.bold: true
                        color: "#FFFFFF"
                    }

                    Text {
                        text: backend.statusText
                        font.pixelSize: 12
                        color: "#9AA0A6"
                    }
                }

                Label {
                    text: qsTr("Current Mode") + ": " + backend.currentMode
                    font.pixelSize: 12
                    color: "#D0D5DD"
                }
            }
        }

        // Primary Action Button (Space to toggle)
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.max(8, theme.radius)
            color: "#181A20"

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 14

                Button {
                    id: primaryToggleBtn
                    Layout.preferredWidth: 260
                    Layout.preferredHeight: 64
                    highlighted: true
                    Material.accent: backend.isConnected ? "#FF453A" : theme.accent

                    contentItem: Text {
                        text: backend.isConnected ? qsTr("Disconnect") : qsTr("Connect")
                        font.pixelSize: 18
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: backend.isConnected ? "white" : theme.accentForeground
                    }

                    onClicked: backend.toggleWarp()
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: qsTr("Space - Toggle Connection")
                    font.pixelSize: 12
                    color: "#7E8691"
                }
            }
        }

        // Mode Selection Panel
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: qsTr("Change Mode")
                font.pixelSize: 14
                font.bold: true
                color: "#FFFFFF"
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: backend.availableModes

                    Button {
                        text: modelData
                        flat: backend.currentMode !== modelData
                        highlighted: backend.currentMode === modelData
                        onClicked: backend.setMode(modelData)
                    }
                }
            }
        }

        // Service & Registration Actions
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Button {
                text: qsTr("Start Service")
                enabled: !backend.isServiceActive
                onClicked: backend.startService()
            }

            Button {
                text: qsTr("Stop Service")
                enabled: backend.isServiceActive
                onClicked: backend.stopService()
            }

            Button {
                text: qsTr("Register Client")
                onClicked: backend.registerWarp()
            }

            Item { Layout.fillWidth: true }

            BusyIndicator {
                running: backend.isBusy
                implicitWidth: 32
                implicitHeight: 32
            }
        }

        // Bottom Info Bar
        Rectangle {
            Layout.fillWidth: true
            height: 32
            radius: 4
            color: "#0E1013"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12

                Text {
                    Layout.fillWidth: true
                    text: backend.lastMessage.length > 0 ? backend.lastMessage : "Ready"
                    font.pixelSize: 11
                    color: "#A0A8B0"
                    elide: Text.ElideRight
                }

                Text {
                    text: "warpman v1.0.1"
                    font.pixelSize: 11
                    color: "#555D68"
                }
            }
        }
    }

    // Help Dialog Overlay
    Rectangle {
        id: helpOverlay
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.75)
        visible: false

        MouseArea {
            anchors.fill: parent
            onClicked: helpOverlay.visible = false
        }

        Rectangle {
            width: 440
            height: 360
            anchors.centerIn: parent
            radius: Math.max(8, theme.radius)
            color: "#1E2028"
            border.color: theme.accent
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 16

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "⌨ " + qsTr("Keyboard Shortcuts")
                        font.pixelSize: 18
                        font.bold: true
                        color: "#FFFFFF"
                        Layout.fillWidth: true
                    }
                    Button {
                        text: "✕"
                        flat: true
                        onClicked: helpOverlay.visible = false
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Label { text: "<b>[ Space ]</b> : " + qsTr("Space - Toggle Connection"); font.pixelSize: 13 }
                    Label { text: "<b>[ C ]</b> : " + qsTr("Connect"); font.pixelSize: 13 }
                    Label { text: "<b>[ D ]</b> : " + qsTr("Disconnect"); font.pixelSize: 13 }
                    Label { text: "<b>[ R ]</b> : " + qsTr("R - Refresh Status"); font.pixelSize: 13 }
                    Label { text: "<b>[ ? ]</b> : " + qsTr("? - Toggle Help"); font.pixelSize: 13 }
                    Label { text: "<b>[ Q ]</b> : " + qsTr("Q - Quit"); font.pixelSize: 13 }
                }

                Item { Layout.fillHeight: true }

                Button {
                    Layout.alignment: Qt.AlignRight
                    text: "Close"
                    highlighted: true
                    onClicked: helpOverlay.visible = false
                }
            }
        }
    }
}
