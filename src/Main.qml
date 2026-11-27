import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import Qt.labs.platform as Platform
import "Style.js" as Style

ApplicationWindow {
    id: win

    width: 1060
    height: 700
    minimumWidth: 780
    minimumHeight: 520
    visible: true
    title: qsTr("Cloudflare WARP Manager")
    color: theme.background

    Material.theme: Material.Dark
    Material.accent: theme.accent
    Material.primary: theme.accent
    Material.foreground: theme.foreground
    Material.background: theme.panel
    Material.roundedScale: theme.radius

    // Dialog state
    readonly property bool dialogOpen: sudoGateDialog.visible || installDialog.visible
                                       || serviceDialog.visible || registrationDialog.visible
                                       || helpOverlay.visible || textSizePopup.visible
    readonly property bool typing: (win.activeFocusItem instanceof TextInput || win.activeFocusItem instanceof TextEdit)
                                   || dialogOpen

    // Startup Checks
    Component.onCompleted: {
        if (backend) {
            backend.checkStartupState()
        }
    }

    // Window Close / Minimize to Tray Handling
    function handleUiClose() {
        if (backend && backend.minimizeToTray) {
            win.hide()
            if (!backend.hasShownTrayTip) {
                backend.hasShownTrayTip = true
                backend.sendNotification(qsTr("Cloudflare WARP"),
                                         qsTr("Warpman is running in the system tray. Click the tray icon to restore."))
            }
        } else {
            if (backend) {
                backend.shutdownAndQuit()
            } else {
                Qt.quit()
            }
        }
    }

    onClosing: function(close) {
        close.accepted = false
        handleUiClose()
    }

    // Text size preference ladder (identical to ledger-app)
    function textSizeLabel(percent) {
        if (percent <= 85)
            return qsTr("Small");
        if (percent <= 100)
            return qsTr("Default");
        if (percent <= 115)
            return qsTr("Large");
        if (percent <= 130)
            return qsTr("Larger");
        return qsTr("Largest");
    }

    function announceTextSize() {
        var size = (typeof settings !== "undefined" && settings) ? settings.textSize : 100;
        toast.show(qsTr("Text size: %1 (%2%)").arg(textSizeLabel(size)).arg(size));
    }

    function zoomText(delta) {
        if (typeof settings !== "undefined" && settings) {
            if (delta > 0)
                settings.increaseTextSize();
            else
                settings.decreaseTextSize();
        }
        announceTextSize();
    }

    function resetTextSize() {
        if (typeof settings !== "undefined" && settings)
            settings.resetTextSize();
        announceTextSize();
    }

    function statusNoticeColor() {
        if (backend && backend.isConnected)
            return theme.green;
        if (backend && backend.isTransitioning)
            return theme.yellow;
        if (backend && !backend.isServiceActive)
            return theme.red;
        return theme.muted;
    }

    function announceMode() {
        if (backend && backend.currentMode)
            toast.show(qsTr("Mode set to: %1").arg(backend.currentMode.toUpperCase()));
    }

    // System Tray Icon
    Platform.SystemTrayIcon {
        id: trayIcon
        visible: true
        icon.name: "network-vpn"
        icon.source: "qrc:/warpman.svg"
        tooltip: "Cloudflare WARP: " + (backend ? backend.statusText : "")

        menu: Platform.Menu {
            Platform.MenuItem {
                text: qsTr("Open Warpman")
                onTriggered: {
                    win.show()
                    win.raise()
                    win.requestActivate()
                }
            }
            Platform.MenuItem {
                text: backend ? backend.buttonText : qsTr("Connect")
                enabled: !(backend && backend.isTransitioning)
                onTriggered: if (backend) backend.toggleWarp()
            }
            Platform.MenuItem {
                text: qsTr("Current Mode") + ": " + ((backend && backend.currentMode) ? backend.currentMode.toUpperCase() : "WARP")
                enabled: false
            }
            Platform.MenuSeparator {}
            Platform.MenuItem {
                text: qsTr("Quit Warpman")
                onTriggered: Qt.quit()
            }
            Platform.MenuItem {
                text: qsTr("Quit (Disable All Services)")
                onTriggered: if (backend) backend.shutdownAndQuit()
            }
        }

        onActivated: function(reason) {
            if (reason === Platform.SystemTrayIcon.Trigger || reason === Platform.SystemTrayIcon.DoubleClick) {
                if (win.visible) {
                    win.hide()
                } else {
                    win.show()
                    win.raise()
                    win.requestActivate()
                }
            }
        }
    }

    // Backend Signals
    Connections {
        target: backend
        function onSudoGateRequested() {
            sudoGateDialog.visible = true
            sudoPasswordField.forceActiveFocus()
        }
        function onSudoGateActiveChanged() {
            sudoGateDialog.visible = backend.sudoGateActive
            if (backend.sudoGateActive) {
                sudoPasswordField.forceActiveFocus()
            }
        }
        function onSudoAuthFailedChanged() {
            if (backend && backend.sudoAuthFailed) {
                sudoPasswordField.selectAll()
                sudoPasswordField.forceActiveFocus()
            }
        }
        function onInstallPromptRequested() {
            installDialog.visible = true
        }
        function onServicePromptRequested() {
            serviceDialog.visible = true
        }
        function onRegistrationPromptRequested() {
            registrationDialog.visible = true
        }
        function onNotificationRequested(title, message) {
            toast.show(title + ": " + message)
        }
    }

    // Keyboard & Keypad Shortcuts (with full keypad + and - support)
    Shortcut {
        sequence: "Space"
        context: Qt.ApplicationShortcut
        enabled: !win.typing && !(win.activeFocusItem instanceof Button && win.activeFocusItem !== mainActionBtn)
        onActivated: if (backend) backend.toggleWarp()
    }
    Shortcut {
        sequence: "Q"
        context: Qt.ApplicationShortcut
        enabled: !win.typing
        onActivated: handleUiClose()
    }
    Shortcut {
        sequence: "?"
        context: Qt.ApplicationShortcut
        enabled: helpOverlay.visible || !win.dialogOpen
        onActivated: helpOverlay.visible = !helpOverlay.visible
    }
    Shortcut {
        sequence: "R"
        context: Qt.ApplicationShortcut
        enabled: !win.typing
        onActivated: {
            if (backend) {
                backend.refreshStatus()
                toast.show(qsTr("Status refreshed"))
            }
        }
    }
    Shortcut {
        sequence: "C"
        context: Qt.ApplicationShortcut
        enabled: !win.typing
        onActivated: if (backend) backend.connectWarp()
    }
    Shortcut {
        sequence: "D"
        context: Qt.ApplicationShortcut
        enabled: !win.typing
        onActivated: if (backend) backend.disconnectWarp()
    }
    // Zoom shortcuts covering keypad, main row, and standard keys
    Shortcut {
        sequences: [StandardKey.ZoomIn, "Ctrl+=", "Ctrl++"]
        context: Qt.ApplicationShortcut
        onActivated: win.zoomText(1)
    }
    Shortcut {
        sequences: [StandardKey.ZoomOut, "Ctrl+-"]
        context: Qt.ApplicationShortcut
        onActivated: win.zoomText(-1)
    }
    Shortcut {
        sequence: "Ctrl+0"
        context: Qt.ApplicationShortcut
        onActivated: win.resetTextSize()
    }
    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: win.dialogOpen
        onActivated: {
            if (textSizePopup.visible) {
                textSizePopup.close()
                return
            }
            if (helpOverlay.visible) {
                helpOverlay.visible = false
                return
            }
            if (sudoGateDialog.visible) {
                sudoGateDialog.visible = false
                if (backend) backend.dismissSudoGate()
                return
            }
            if (serviceDialog.visible) {
                serviceDialog.visible = false
                return
            }
            if (registrationDialog.visible) {
                registrationDialog.visible = false
                return
            }
            if (installDialog.visible && backend && backend.isInstalled) {
                installDialog.visible = false
                return
            }
        }
    }

    // ── Main UI Layout (Mirroring ledger-app exact visual hierarchy) ────────
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── 1. Top Header Bar (implicitHeight: Style.dp(80)) ───────────────
        Rectangle {
            id: headerBar
            Layout.fillWidth: true
            implicitHeight: Style.dp(80)
            color: theme.background

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                spacing: 20

                // Brand Area
                RowLayout {
                    spacing: 12

                    Rectangle {
                        width: 12
                        height: 12
                        radius: Math.min(3, theme.radius)
                        color: theme.accent
                        Layout.alignment: Qt.AlignVCenter
                    }

                    ColumnLayout {
                        spacing: 2

                        Text {
                            text: qsTr("WARPMAN")
                            color: theme.foreground
                            font.pixelSize: Style.fs(19)
                            font.bold: true
                            font.letterSpacing: 3
                        }
                        Text {
                            text: qsTr("Cloudflare WARP Manager")
                            color: theme.muted
                            font.pixelSize: Style.fs(11)
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Metrics Area (Mirroring ledger-app TO RECEIVE / TO PAY metrics)
                RowLayout {
                    spacing: 20
                    Layout.alignment: Qt.AlignVCenter

                    ColumnLayout {
                        spacing: 1
                        Text {
                            text: qsTr("STATUS")
                            color: theme.muted
                            font.pixelSize: Style.fs(11)
                            font.bold: true
                            font.letterSpacing: 0.8
                        }
                        RowLayout {
                            spacing: 6
                            Rectangle {
                                width: 8
                                height: 8
                                radius: 4
                                color: (backend && backend.isConnected) ? theme.green
                                     : ((backend && backend.isTransitioning) ? theme.yellow
                                     : ((backend && backend.isServiceActive) ? theme.accent : theme.red))
                            }
                            Text {
                                text: (backend && backend.isConnecting) ? qsTr("CONNECTING")
                                    : ((backend && backend.isDisconnecting) ? qsTr("DISCONNECTING")
                                    : ((backend && backend.isConnected) ? qsTr("CONNECTED")
                                    : ((backend && backend.isServiceActive) ? qsTr("DISCONNECTED") : qsTr("OFFLINE"))))
                                color: (backend && backend.isConnected) ? theme.green
                                     : ((backend && backend.isTransitioning) ? theme.yellow : theme.foreground)
                                font.pixelSize: Style.fs(16)
                                font.bold: true
                            }
                        }
                    }

                    Rectangle {
                        width: 1
                        height: 28
                        color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.12)
                    }

                    ColumnLayout {
                        spacing: 1
                        Text {
                            text: qsTr("MODE")
                            color: theme.muted
                            font.pixelSize: Style.fs(11)
                            font.bold: true
                            font.letterSpacing: 0.8
                        }
                        Text {
                            text: (backend && backend.currentMode) ? backend.currentMode.toUpperCase() : "WARP"
                            color: theme.accent
                            font.pixelSize: Style.fs(16)
                            font.bold: true
                        }
                    }

                    Rectangle {
                        width: 1
                        height: 28
                        color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.12)
                    }

                    // Privilege / Authorization Badge
                    Rectangle {
                        implicitWidth: privRow.implicitWidth + 20
                        implicitHeight: Style.dp(30)
                        radius: Math.min(4, theme.radius)
                        color: privArea.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
                        border.width: 1
                        border.color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.14)

                        RowLayout {
                            id: privRow
                            anchors.centerIn: parent
                            spacing: 6
                            Rectangle {
                                width: 7
                                height: 7
                                radius: 3.5
                                color: (backend && backend.isElevated) ? theme.green : theme.yellow
                            }
                            Text {
                                text: (backend && backend.isElevated) ? qsTr("Elevated") : qsTr("Unprivileged")
                                color: theme.muted
                                font.pixelSize: Style.fs(12)
                            }
                        }
                        MouseArea {
                            id: privArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: !(backend && backend.isElevated) ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (!(backend && backend.isElevated)) {
                                    sudoGateDialog.visible = true
                                    sudoPasswordField.forceActiveFocus()
                                }
                            }
                        }
                    }

                    // ── In-UI Text Size ("Aa") Button & Popup Menu ─────────
                    FlatButton {
                        id: textSizeButton
                        objectName: "textSizeButton"
                        text: qsTr("Aa")
                        active: textSizePopup.visible
                        implicitHeight: Style.dp(32)
                        onClicked: textSizePopup.open()

                        ToolTip.visible: hovered
                        ToolTip.delay: 400
                        ToolTip.text: qsTr("Change UI Text Size")

                        Popup {
                            id: textSizePopup
                            parent: textSizeButton
                            x: textSizeButton.width - width
                            y: textSizeButton.height + 6
                            width: Style.dp(236)
                            padding: 6

                            background: Rectangle {
                                color: theme.panel
                                radius: Math.min(6, theme.radius)
                                border.width: 1
                                border.color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.16)
                            }

                            contentItem: ColumnLayout {
                                spacing: 2

                                Text {
                                    text: qsTr("TEXT SIZE") + " · " + (settings ? settings.textSize : 100) + "%"
                                    color: theme.muted
                                    font.pixelSize: Style.fs(11)
                                    font.bold: true
                                    font.letterSpacing: 0.8
                                    Layout.leftMargin: 8
                                    Layout.topMargin: 4
                                    Layout.bottomMargin: 4
                                }

                                Repeater {
                                    model: settings ? settings.textSizes : [85, 100, 115, 130, 150]
                                    delegate: FlatButton {
                                        Layout.fillWidth: true
                                        text: win.textSizeLabel(modelData) + " (" + modelData + "%)"
                                        active: settings && settings.textSize === modelData
                                        onClicked: {
                                            if (settings) {
                                                settings.textSize = modelData;
                                                win.announceTextSize();
                                            }
                                            textSizePopup.close();
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 4
                                    implicitHeight: 1
                                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.12)
                                }

                                FlatButton {
                                    Layout.fillWidth: true
                                    text: qsTr("Reset (%1%)").arg(100)
                                    onClicked: {
                                        win.resetTextSize();
                                        textSizePopup.close();
                                    }
                                }

                                Text {
                                    text: qsTr("Ctrl + / Ctrl − to change · Ctrl 0 to reset")
                                    color: theme.muted
                                    font.pixelSize: Style.fs(10)
                                    wrapMode: Text.Wrap
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 8
                                    Layout.rightMargin: 8
                                    Layout.topMargin: 4
                                    Layout.bottomMargin: 2
                                }
                            }
                        }
                    }

                    // Primary Connect / Disconnect Action Button
                    AccentButton {
                        text: (backend && backend.isConnected) ? qsTr("Disconnect") : qsTr("Connect")
                        danger: (backend && backend.isConnected)
                        enabled: !(backend && backend.isTransitioning)
                        onClicked: if (backend) backend.toggleWarp()
                    }
                }
            }
        }

        // ── 2. Mode Tabs & Secondary Bar (implicitHeight: Style.dp(52)) ────
        Rectangle {
            id: modeBar
            Layout.fillWidth: true
            implicitHeight: Style.dp(52)
            color: theme.background

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                spacing: 4

                // Navigation Tabs (Mirroring ledger-app Filter Tabs)
                Repeater {
                    model: backend ? backend.availableModes : ["warp", "doh", "proxy"]

                    delegate: Item {
                        implicitWidth: modeTabText.implicitWidth + 26
                        implicitHeight: Style.dp(52)

                        Text {
                            id: modeTabText
                            anchors.centerIn: parent
                            text: modelData.toUpperCase()
                            color: (backend && backend.currentMode === modelData) ? theme.foreground : theme.muted
                            font.pixelSize: Style.fs(13)
                            font.bold: (backend && backend.currentMode === modelData)
                            font.letterSpacing: 0.6
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 2
                            color: theme.accent
                            visible: (backend && backend.currentMode === modelData)
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) {
                                    backend.setMode(modelData)
                                    win.announceMode()
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Quick Tools on right of Mode Bar
                RowLayout {
                    spacing: 12
                    Layout.alignment: Qt.AlignVCenter

                    CheckBox {
                        Layout.alignment: Qt.AlignVCenter
                        text: qsTr("Minimize to tray")
                        checked: backend ? backend.minimizeToTray : true
                        font.pixelSize: Style.fs(12)
                        onToggled: if (backend) backend.minimizeToTray = checked
                    }

                    FlatButton {
                        Layout.alignment: Qt.AlignVCenter
                        text: "↻ R"
                        implicitHeight: Style.dp(30)
                        ToolTip.visible: hovered
                        ToolTip.text: qsTr("R - Refresh Status")
                        ToolTip.delay: 300
                        onClicked: {
                            if (backend) {
                                backend.refreshStatus()
                                toast.show(qsTr("Status refreshed"))
                            }
                        }
                    }

                    FlatButton {
                        Layout.alignment: Qt.AlignVCenter
                        text: "?"
                        implicitHeight: Style.dp(30)
                        ToolTip.visible: hovered
                        ToolTip.text: qsTr("? - Keyboard shortcuts")
                        ToolTip.delay: 300
                        onClicked: helpOverlay.visible = !helpOverlay.visible
                    }
                }
            }
        }

        // ── 3. Main Body Two-Pane Workspace (Mirroring ledger-app Layout) ──
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // ── Left Main Workspace ─────────────────────────────────────────
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ScrollView {
                    id: leftScroll
                    anchors.fill: parent
                    clip: true
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical.policy: ScrollBar.AsNeeded

                    ColumnLayout {
                        x: 24
                        y: 20
                        width: leftScroll.availableWidth - 48
                        spacing: 20

                        // Status Overview Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: heroRow.implicitHeight + Style.dp(32)
                            radius: Math.min(6, theme.radius)
                            color: theme.panel
                            border.width: 1
                            border.color: (backend && backend.isConnected) ? Qt.rgba(theme.green.r, theme.green.g, theme.green.b, 0.35)
                                        : ((backend && backend.isTransitioning) ? Qt.rgba(theme.yellow.r, theme.yellow.g, theme.yellow.b, 0.35)
                                        : ((backend && backend.isServiceActive) ? Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.12)
                                        : Qt.rgba(theme.red.r, theme.red.g, theme.red.b, 0.35)))

                            RowLayout {
                                id: heroRow
                                anchors.fill: parent
                                anchors.leftMargin: 20
                                anchors.rightMargin: 20
                                spacing: 16

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    width: Style.dp(14)
                                    height: Style.dp(14)
                                    radius: Style.dp(7)
                                    color: (backend && backend.isConnected) ? theme.green
                                         : ((backend && backend.isTransitioning) ? theme.yellow
                                         : ((backend && backend.isServiceActive) ? theme.accent : theme.red))

                                    SequentialAnimation on opacity {
                                        running: backend ? backend.isTransitioning : false
                                        loops: Animation.Infinite
                                        NumberAnimation { from: 1.0; to: 0.25; duration: 550; easing.type: Easing.InOutQuad }
                                        NumberAnimation { from: 0.25; to: 1.0; duration: 550; easing.type: Easing.InOutQuad }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 3

                                    Text {
                                        Layout.fillWidth: true
                                        text: (backend && backend.isConnecting) ? qsTr("Connecting to Cloudflare edge...")
                                            : ((backend && backend.isDisconnecting) ? qsTr("Disconnecting tunnel...")
                                            : ((backend && backend.isConnected) ? qsTr("Tunnel Connected & Encrypted")
                                            : ((backend && backend.isServiceActive) ? qsTr("Disconnected (Ready)")
                                            : qsTr("Service Offline"))))
                                        font.pixelSize: Style.fs(18)
                                        font.bold: true
                                        color: theme.foreground
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: (backend && backend.isConnecting) ? qsTr("Negotiating cryptographic keys with Cloudflare...")
                                            : ((backend && backend.isDisconnecting) ? qsTr("Restoring direct network routing...")
                                            : ((backend && backend.isConnected) ? qsTr("All traffic is securely encapsulated and protected by WARP.")
                                            : (backend ? backend.statusText : "")))
                                        font.pixelSize: Style.fs(12)
                                        color: (backend && backend.isTransitioning) ? theme.accent : theme.muted
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                Chip {
                                    Layout.alignment: Qt.AlignVCenter
                                    label: (backend && backend.isRegistered) ? qsTr("REGISTERED") : qsTr("NOT REGISTERED")
                                    tint: (backend && backend.isRegistered) ? theme.green : theme.red
                                    interactive: !(backend && backend.isRegistered)
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: !(backend && backend.isRegistered) ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (backend && !backend.isRegistered)
                                                registrationDialog.visible = true
                                        }
                                    }
                                }
                            }
                        }

                        // Central Action Hero Area
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: actionCol.implicitHeight + Style.dp(40)
                            radius: Math.min(6, theme.radius)
                            color: theme.panel
                            border.width: 1
                            border.color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)

                            ColumnLayout {
                                id: actionCol
                                anchors.centerIn: parent
                                spacing: 14

                                Button {
                                    id: mainActionBtn
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: Math.min(Style.dp(340), parent.width - 40)
                                    implicitHeight: Style.dp(56)

                                    property bool danger: (backend && backend.isConnected)

                                    HoverHandler {
                                        cursorShape: mainActionBtn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    }

                                    contentItem: Text {
                                        text: (backend && backend.isConnecting) ? qsTr("Connecting...")
                                            : ((backend && backend.isDisconnecting) ? qsTr("Disconnecting...")
                                            : (backend ? backend.buttonText : qsTr("Connect")))
                                        font.pixelSize: Style.fs(18)
                                        font.bold: true
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        color: mainActionBtn.danger ? "#ffffff"
                                             : ((backend && backend.isTransitioning) ? "#000000" : theme.accentForeground)
                                    }

                                    background: Rectangle {
                                        radius: Math.min(4, theme.radius)
                                        color: mainActionBtn.danger ? theme.red
                                             : ((backend && backend.isTransitioning) ? theme.yellow : theme.accent)
                                        opacity: mainActionBtn.enabled ? (mainActionBtn.pressed ? 0.78 : mainActionBtn.hovered ? 0.90 : 1.0) : 0.40
                                        border.width: mainActionBtn.visualFocus ? 2 : 0
                                        border.color: theme.foreground
                                    }

                                    onClicked: if (backend) backend.toggleWarp()
                                }

                                ColumnLayout {
                                    Layout.alignment: Qt.AlignHCenter
                                    spacing: 4

                                    RowLayout {
                                        Layout.alignment: Qt.AlignHCenter
                                        spacing: 8

                                        Rectangle {
                                            width: Style.dp(8)
                                            height: Style.dp(8)
                                            radius: Style.dp(4)
                                            color: (backend && backend.isConnected) ? theme.green
                                                 : ((backend && backend.isTransitioning) ? theme.yellow
                                                 : ((backend && backend.isServiceActive) ? theme.muted : theme.red))
                                        }

                                        Text {
                                            text: (backend && backend.isConnecting) ? qsTr("Status: Connecting to Cloudflare WARP...")
                                                : ((backend && backend.isDisconnecting) ? qsTr("Status: Disconnecting from tunnel...")
                                                : ((backend && backend.isBusy) ? (backend.lastMessage.length > 0 ? qsTr("Status: ") + backend.lastMessage : qsTr("Status: Processing..."))
                                                : ((backend && backend.isConnected) ? qsTr("Status: Connected (Tunnel Active)")
                                                : ((backend && backend.isServiceActive) ? qsTr("Status: Disconnected (Ready)")
                                                : qsTr("Status: Service stopped")))))
                                            font.pixelSize: Style.fs(12)
                                            color: (backend && backend.isConnected) ? theme.green
                                                 : ((backend && backend.isTransitioning) ? theme.yellow : theme.muted)
                                        }
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: qsTr("Press Space or click button to toggle")
                                        font.pixelSize: Style.fs(11)
                                        color: theme.muted
                                    }
                                }
                            }
                        }

                        // Mode Description Surface
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: modeDescCol.implicitHeight + Style.dp(28)
                            radius: Math.min(6, theme.radius)
                            color: theme.panel
                            border.width: 1
                            border.color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)

                            ColumnLayout {
                                id: modeDescCol
                                anchors.fill: parent
                                anchors.margins: 18
                                spacing: 8

                                RowLayout {
                                    spacing: 8
                                    Text {
                                        text: qsTr("CURRENT OPERATION")
                                        color: theme.muted
                                        font.pixelSize: Style.fs(11)
                                        font.bold: true
                                        font.letterSpacing: 0.8
                                    }
                                    Chip {
                                        label: (backend && backend.currentMode) ? backend.currentMode.toUpperCase() : "WARP"
                                        tint: theme.accent
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: backend ? backend.modeDescription : ""
                                    font.pixelSize: Style.fs(13)
                                    color: theme.foreground
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }

                        Item { Layout.preferredHeight: Style.dp(12) }
                    }
                }
            }

            // ── Right Detail & Service Pane (Mirroring ledger-app DetailPane) ─
            Rectangle {
                id: servicePane
                Layout.preferredWidth: Style.dp(360)
                Layout.fillHeight: true
                color: theme.darkerBackground

                // 1px left separator border (identical to ledger-app DetailPane line 22)
                Rectangle {
                    width: 1
                    height: parent.height
                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)
                }

                ScrollView {
                    id: rightScroll
                    anchors.fill: parent
                    clip: true
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical.policy: ScrollBar.AsNeeded

                    ColumnLayout {
                        x: 24
                        y: 24
                        width: rightScroll.availableWidth - 48
                        spacing: 20

                        // Pane Header
                        Text {
                            text: qsTr("DAEMON & SERVICES")
                            color: theme.muted
                            font.pixelSize: Style.fs(11)
                            font.bold: true
                            font.letterSpacing: 0.8
                        }

                        // Service Status Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: svcCardCol.implicitHeight + 24
                            radius: Math.min(6, theme.radius)
                            color: theme.panel
                            border.width: 1
                            border.color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)

                            ColumnLayout {
                                id: svcCardCol
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 10

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: qsTr("Service (warp-svc)")
                                        color: theme.foreground
                                        font.pixelSize: Style.fs(14)
                                        font.bold: true
                                        Layout.fillWidth: true
                                    }
                                    Chip {
                                        label: (backend && backend.isServiceActive) ? qsTr("ACTIVE") : qsTr("STOPPED")
                                        tint: (backend && backend.isServiceActive) ? theme.green : theme.red
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: (backend && backend.isServiceActive)
                                          ? qsTr("Background systemd daemon is running and monitoring network.")
                                          : qsTr("Service is offline. Tunnel cannot be established.")
                                    color: theme.muted
                                    font.pixelSize: Style.fs(12)
                                    wrapMode: Text.WordWrap
                                }

                                RowLayout {
                                    spacing: 8
                                    FlatButton {
                                        text: qsTr("Start Service")
                                        enabled: !(backend && backend.isServiceActive)
                                        onClicked: if (backend) backend.startService()
                                    }
                                    FlatButton {
                                        text: qsTr("Stop Service")
                                        danger: true
                                        enabled: backend && (backend.isServiceActive || backend.isTaskbarActive || backend.isTaskbarEnabled)
                                        onClicked: if (backend) backend.stopService()
                                    }
                                }
                            }
                        }

                        // Taskbar Status Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: taskbarCol.implicitHeight + 24
                            radius: Math.min(6, theme.radius)
                            color: theme.panel
                            border.width: 1
                            border.color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)

                            ColumnLayout {
                                id: taskbarCol
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: qsTr("Taskbar Process")
                                        color: theme.foreground
                                        font.pixelSize: Style.fs(14)
                                        font.bold: true
                                        Layout.fillWidth: true
                                    }
                                    Chip {
                                        label: (backend && backend.isTaskbarActive)
                                               ? qsTr("RUNNING")
                                               : ((backend && backend.isTaskbarEnabled) ? qsTr("ENABLED") : qsTr("STOPPED"))
                                        tint: (backend && backend.isTaskbarActive)
                                              ? theme.yellow
                                              : ((backend && backend.isTaskbarEnabled) ? theme.blue : theme.muted)
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: (backend && backend.isTaskbarActive)
                                          ? qsTr("Desktop /usr/bin/warp-taskbar process is active.")
                                          : ((backend && backend.isTaskbarEnabled)
                                             ? qsTr("warp-taskbar is enabled and will automatically start upon login/reboot.")
                                             : qsTr("warp-taskbar is stopped and masked (will not start upon login/reboot)."))
                                    color: theme.muted
                                    font.pixelSize: Style.fs(12)
                                    wrapMode: Text.WordWrap
                                }

                                RowLayout {
                                    spacing: 8
                                    FlatButton {
                                        visible: backend && (backend.isTaskbarActive || backend.isTaskbarEnabled)
                                        text: qsTr("Stop & Disable Taskbar")
                                        danger: true
                                        onClicked: if (backend) backend.stopWarpTaskbar()
                                    }
                                    FlatButton {
                                        visible: backend && (!backend.isTaskbarActive && !backend.isTaskbarEnabled)
                                        text: qsTr("Enable Taskbar")
                                        onClicked: if (backend) backend.enableWarpTaskbar()
                                    }
                                }
                            }
                        }

                        // Registration Status Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: regCardCol.implicitHeight + 24
                            radius: Math.min(6, theme.radius)
                            color: theme.panel
                            border.width: 1
                            border.color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)

                            ColumnLayout {
                                id: regCardCol
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: qsTr("Registration")
                                        color: theme.foreground
                                        font.pixelSize: Style.fs(14)
                                        font.bold: true
                                        Layout.fillWidth: true
                                    }
                                    Chip {
                                        label: (backend && backend.isRegistered) ? qsTr("VALID") : qsTr("MISSING")
                                        tint: (backend && backend.isRegistered) ? theme.green : theme.red
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: (backend && backend.isRegistered)
                                          ? qsTr("Client is registered and authenticated with Cloudflare.")
                                          : qsTr("Device registration required to establish tunnels.")
                                    color: theme.muted
                                    font.pixelSize: Style.fs(12)
                                    wrapMode: Text.WordWrap
                                }

                                FlatButton {
                                    text: qsTr("Register Client")
                                    onClicked: if (backend) backend.registerWarp()
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                }
            }
        }

        // ── 4. Bottom Status Bar (implicitHeight: Style.dp(36)) ────────────
        Rectangle {
            id: statusBar
            Layout.fillWidth: true
            implicitHeight: Style.dp(36)
            color: theme.darkerBackground

            Rectangle {
                anchors.top: parent.top
                width: parent.width
                height: 1
                color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                spacing: 12

                Text {
                    id: statusNotice
                    text: (backend && backend.lastMessage.length > 0)
                          ? backend.lastMessage
                          : ((backend && backend.isConnected) ? qsTr("Tunnel active and protected") : qsTr("Ready"))
                    color: win.statusNoticeColor()
                    font.pixelSize: Style.fs(12)
                    elide: Text.ElideRight
                    Layout.fillWidth: true

                    MouseArea {
                        id: noticeMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }
                    ToolTip.visible: noticeMouseArea.containsMouse && statusNotice.truncated
                    ToolTip.text: statusNotice.text
                    ToolTip.delay: 300
                }

                Text {
                    text: qsTr("Space toggle · C connect · D disconnect · R refresh · ? shortcuts")
                    color: theme.muted
                    font.pixelSize: Style.fs(11)
                    elide: Text.ElideRight
                }

                Text {
                    text: "warpman v1.1.4"
                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.25)
                    font.pixelSize: Style.fs(10)
                }
            }
        }
    }

    // ── Floating Toast Banner ─────────────────────────────────────────────
    NotificationBanner {
        id: toast
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Style.dp(44)
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 24
        anchors.rightMargin: 24
    }

    // ── Help Overlay ──────────────────────────────────────────────────────
    HelpOverlay {
        id: helpOverlay
        anchors.fill: parent
        visible: false
    }

    // ── Modal Dialog: Sudo Elevation Gate ─────────────────────────────────
    Rectangle {
        id: sudoGateDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.72)
        visible: false
        z: 70

        MouseArea {
            anchors.fill: parent
            onClicked: {
                sudoGateDialog.visible = false
                if (backend) backend.dismissSudoGate()
            }
        }

        Rectangle {
            id: sudoGateCard
            width: Math.min(Style.dp(520), parent.width - 40)
            height: Math.min(sudoGateCol.implicitHeight + Style.dp(48), parent.height - 40)
            anchors.centerIn: parent
            radius: Math.min(8, theme.radius)
            color: theme.panel
            border.width: 1
            border.color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.40)

            MouseArea { anchors.fill: parent }

            ScrollView {
                id: sudoScroll
                anchors.fill: parent
                anchors.margins: Style.dp(24)
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                    id: sudoGateCol
                    width: sudoScroll.availableWidth
                    spacing: 16

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: qsTr("Administrative Authorization")
                            font.pixelSize: Style.fs(18)
                            font.bold: true
                            color: theme.foreground
                            Layout.fillWidth: true
                        }
                        FlatButton {
                            text: "✕"
                            implicitHeight: Style.dp(28)
                            onClicked: {
                                sudoGateDialog.visible = false
                                if (backend) backend.dismissSudoGate()
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Warpman requires root privileges to manage the warp-svc service. Enter your sudo password or use the system Polkit dialog:")
                        font.pixelSize: Style.fs(13)
                        color: theme.foreground
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        property bool showPassword: false

                        Field {
                            id: sudoPasswordField
                            Layout.fillWidth: true
                            placeholderText: qsTr("Enter sudo password...")
                            echoMode: parent.showPassword ? TextInput.Normal : TextInput.Password
                            font.pixelSize: Style.fs(13)
                            focus: true
                            onAccepted: {
                                if (text.length > 0 && backend) {
                                    if (backend.authenticateSudo(text))
                                        sudoGateDialog.visible = false
                                }
                            }
                        }

                        FlatButton {
                            implicitHeight: Style.dp(38)
                            text: parent.showPassword ? "🙈" : "👁"
                            ToolTip.visible: hovered
                            ToolTip.text: parent.showPassword ? qsTr("Hide password") : qsTr("Show password")
                            ToolTip.delay: 300
                            onClicked: parent.showPassword = !parent.showPassword
                        }

                        AccentButton {
                            text: qsTr("Authorize")
                            enabled: sudoPasswordField.text.length > 0 && !(backend ? backend.isBusy : false)
                            onClicked: {
                                if (backend && backend.authenticateSudo(sudoPasswordField.text))
                                    sudoGateDialog.visible = false
                            }
                        }
                    }

                    Text {
                        visible: backend ? backend.sudoAuthFailed : false
                        Layout.fillWidth: true
                        text: "❌ " + ((backend && backend.lastAuthError.length > 0) ? backend.lastAuthError : qsTr("Authentication failed. Please check password or use System Prompt."))
                        font.pixelSize: Style.fs(12)
                        color: theme.red
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        FlatButton {
                            text: qsTr("Run Unprivileged")
                            onClicked: {
                                sudoPasswordField.text = ""
                                sudoGateDialog.visible = false
                                if (backend) backend.dismissSudoGate()
                            }
                        }

                        Item { Layout.fillWidth: true }

                        AccentButton {
                            text: qsTr("System Dialog (Polkit)")
                            onClicked: {
                                sudoPasswordField.text = ""
                                if (backend && backend.requestPolkitAuthorization())
                                    sudoGateDialog.visible = false
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Modal Dialog: WARP Not Installed ──────────────────────────────────
    Rectangle {
        id: installDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.72)
        visible: false
        z: 70

        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (backend && backend.isInstalled)
                    installDialog.visible = false
            }
        }

        Rectangle {
            id: installCard
            width: Math.min(Style.dp(520), parent.width - 40)
            height: Math.min(installCol.implicitHeight + Style.dp(48), parent.height - 40)
            anchors.centerIn: parent
            radius: Math.min(8, theme.radius)
            color: theme.panel
            border.width: 1
            border.color: (backend && backend.installFailed) ? theme.red : Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.40)

            MouseArea { anchors.fill: parent }

            ScrollView {
                id: installScroll
                anchors.fill: parent
                anchors.margins: Style.dp(24)
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                    id: installCol
                    width: installScroll.availableWidth
                    spacing: 16

                    Text {
                        text: (backend && backend.installFailed) ? qsTr("Installation Failed") : qsTr("Cloudflare WARP Not Installed")
                        font.pixelSize: Style.fs(18)
                        font.bold: true
                        color: theme.foreground
                    }

                    Text {
                        Layout.fillWidth: true
                        text: (backend && backend.installFailed)
                            ? qsTr("Automatic installation could not be completed. Please install Cloudflare WARP manually by running the command below:")
                            : qsTr("Cloudflare WARP (warp-cli) is not installed on this machine. Cloudflare WARP is required for Warpman to function.")
                        font.pixelSize: Style.fs(13)
                        color: theme.foreground
                        wrapMode: Text.WordWrap
                    }

                    Rectangle {
                        visible: backend ? backend.installFailed : false
                        Layout.fillWidth: true
                        implicitHeight: Style.dp(40)
                        radius: Math.min(4, theme.radius)
                        color: theme.darkerBackground
                        border.width: 1
                        border.color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.12)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 8

                            Text {
                                Layout.fillWidth: true
                                text: backend ? backend.suggestedInstallCommand : ""
                                font.family: "monospace"
                                font.pixelSize: Style.fs(12)
                                color: theme.accent
                            }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: 8

                        FlatButton {
                            text: qsTr("Close")
                            onClicked: handleUiClose()
                        }

                        AccentButton {
                            text: (backend && backend.installFailed) ? qsTr("Retry Install") : qsTr("Install Cloudflare WARP")
                            onClicked: if (backend) backend.installWarp()
                        }
                    }
                }
            }
        }
    }

    // ── Modal Dialog: Service Not Running ─────────────────────────────────
    Rectangle {
        id: serviceDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.72)
        visible: false
        z: 70

        MouseArea {
            anchors.fill: parent
            onClicked: serviceDialog.visible = false
        }

        Rectangle {
            id: serviceCard
            width: Math.min(Style.dp(480), parent.width - 40)
            height: Math.min(serviceCol.implicitHeight + Style.dp(48), parent.height - 40)
            anchors.centerIn: parent
            radius: Math.min(8, theme.radius)
            color: theme.panel
            border.width: 1
            border.color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.40)

            MouseArea { anchors.fill: parent }

            ScrollView {
                id: serviceScroll
                anchors.fill: parent
                anchors.margins: Style.dp(24)
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                    id: serviceCol
                    width: serviceScroll.availableWidth
                    spacing: 16

                    Text {
                        text: qsTr("WARP Service Not Running")
                        font.pixelSize: Style.fs(18)
                        font.bold: true
                        color: theme.foreground
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("The Cloudflare WARP background service (warp-svc) is currently stopped. Would you like to start it now?")
                        font.pixelSize: Style.fs(13)
                        color: theme.foreground
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: 8

                        FlatButton {
                            text: qsTr("Later")
                            onClicked: serviceDialog.visible = false
                        }

                        AccentButton {
                            text: qsTr("Start Service")
                            onClicked: {
                                serviceDialog.visible = false
                                if (backend) backend.startService()
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Modal Dialog: Registration Required ───────────────────────────────
    Rectangle {
        id: registrationDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.72)
        visible: false
        z: 70

        MouseArea {
            anchors.fill: parent
            onClicked: registrationDialog.visible = false
        }

        Rectangle {
            id: regCard
            width: Math.min(Style.dp(480), parent.width - 40)
            height: Math.min(regCol.implicitHeight + Style.dp(48), parent.height - 40)
            anchors.centerIn: parent
            radius: Math.min(8, theme.radius)
            color: theme.panel
            border.width: 1
            border.color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.40)

            MouseArea { anchors.fill: parent }

            ScrollView {
                id: regScroll
                anchors.fill: parent
                anchors.margins: Style.dp(24)
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                    id: regCol
                    width: regScroll.availableWidth
                    spacing: 16

                    Text {
                        text: qsTr("WARP Registration Required")
                        font.pixelSize: Style.fs(18)
                        font.bold: true
                        color: theme.foreground
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Missing client registration detected. Would you like to create a new registration now? Terms of Service will be accepted automatically.")
                        font.pixelSize: Style.fs(13)
                        color: theme.foreground
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: 8

                        FlatButton {
                            text: qsTr("Later")
                            onClicked: registrationDialog.visible = false
                        }

                        AccentButton {
                            text: qsTr("Register")
                            onClicked: {
                                registrationDialog.visible = false
                                if (backend) backend.registerWarp()
                            }
                        }
                    }
                }
            }
        }
    }
}
