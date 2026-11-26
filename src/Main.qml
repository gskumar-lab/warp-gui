import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import Qt.labs.platform as Platform
import "Style.js" as Style

ApplicationWindow {
    id: win

    width: Style.dp(860)
    height: Style.dp(680)
    minimumWidth: Style.dp(700)
    minimumHeight: Style.dp(520)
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
                                       || helpOverlay.visible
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

    // Text size is a preference, not a zoom: the whole layout scales with it
    // and the choice is remembered across launches (matching ledger-app).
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

    // Keyboard Shortcuts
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

    // Main Layout
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── 1. Top Navigation & Header Bar (Pinned, ledger-app style) ──────
        Rectangle {
            id: headerBar
            Layout.fillWidth: true
            implicitHeight: Style.dp(70)
            color: theme.background

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Style.dp(24)
                anchors.rightMargin: Style.dp(24)
                spacing: Style.dp(16)

                // Title Area
                RowLayout {
                    spacing: Style.dp(12)

                    Rectangle {
                        width: Style.dp(12)
                        height: Style.dp(12)
                        radius: Math.min(3, theme.radius)
                        color: theme.accent
                        Layout.alignment: Qt.AlignVCenter
                    }

                    ColumnLayout {
                        spacing: Style.dp(2)

                        Text {
                            text: qsTr("WARPMAN")
                            color: theme.foreground
                            font.pixelSize: Style.fs(18)
                            font.bold: true
                            font.letterSpacing: 2.5
                        }
                        Text {
                            text: qsTr("Cloudflare WARP Manager")
                            color: theme.muted
                            font.pixelSize: Style.fs(11)
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Actions and Status
                RowLayout {
                    spacing: Style.dp(12)
                    Layout.alignment: Qt.AlignVCenter

                    CheckBox {
                        Layout.alignment: Qt.AlignVCenter
                        text: qsTr("Minimize to tray")
                        checked: backend ? backend.minimizeToTray : true
                        font.pixelSize: Style.fs(12)
                        onToggled: if (backend) backend.minimizeToTray = checked
                    }

                    Chip {
                        Layout.alignment: Qt.AlignVCenter
                        label: (backend && backend.isElevated) ? qsTr("ELEVATED") : qsTr("UNPRIVILEGED")
                        tint: (backend && backend.isElevated) ? theme.green : theme.yellow
                        interactive: !(backend && backend.isElevated)
                        MouseArea {
                            anchors.fill: parent
                            enabled: !(backend && backend.isElevated)
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                sudoGateDialog.visible = true
                                sudoPasswordField.forceActiveFocus()
                            }
                        }
                    }

                    FlatButton {
                        Layout.alignment: Qt.AlignVCenter
                        visible: !(backend && backend.isElevated)
                        text: qsTr("Authorize")
                        implicitHeight: Style.dp(30)
                        font.pixelSize: Style.fs(12)
                        onClicked: {
                            sudoGateDialog.visible = true
                            sudoPasswordField.forceActiveFocus()
                        }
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

        // ── 2. Scrollable Body Area ───────────────────────────────────────
        ScrollView {
            id: mainScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            ColumnLayout {
                width: mainScroll.availableWidth
                spacing: Style.dp(16)

                Item { Layout.preferredHeight: Style.dp(4) }

                // ── Hero Connection Status Surface ────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: Style.dp(24)
                    Layout.rightMargin: Style.dp(24)
                    implicitHeight: heroRow.implicitHeight + Style.dp(32)
                    radius: Math.min(6, theme.radius)
                    color: theme.panel
                    border.width: 1
                    border.color: (backend && backend.isConnected) ? Qt.rgba(theme.green.r, theme.green.g, theme.green.b, 0.40)
                                : ((backend && backend.isTransitioning) ? Qt.rgba(theme.yellow.r, theme.yellow.g, theme.yellow.b, 0.40)
                                : ((backend && backend.isServiceActive) ? Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.12)
                                : Qt.rgba(theme.red.r, theme.red.g, theme.red.b, 0.40)))

                    RowLayout {
                        id: heroRow
                        anchors.fill: parent
                        anchors.leftMargin: Style.dp(20)
                        anchors.rightMargin: Style.dp(20)
                        spacing: Style.dp(16)

                        // Status dot with breathing animation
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
                            spacing: Style.dp(2)

                            Text {
                                Layout.fillWidth: true
                                text: (backend && backend.isConnecting) ? qsTr("Connecting...")
                                    : ((backend && backend.isDisconnecting) ? qsTr("Disconnecting...")
                                    : ((backend && backend.isConnected) ? qsTr("Connected")
                                    : ((backend && backend.isServiceActive) ? qsTr("Disconnected")
                                    : qsTr("Service Stopped"))))
                                font.pixelSize: Style.fs(18)
                                font.bold: true
                                color: theme.foreground
                            }

                            Text {
                                Layout.fillWidth: true
                                text: (backend && backend.isConnecting) ? qsTr("Negotiating secure cryptographic tunnel with Cloudflare...")
                                    : ((backend && backend.isDisconnecting) ? qsTr("Restoring standard network routing...")
                                    : ((backend && backend.isConnected) ? qsTr("Traffic is encrypted and routed via Cloudflare edge")
                                    : (backend ? backend.statusText : "")))
                                font.pixelSize: Style.fs(12)
                                color: (backend && backend.isTransitioning) ? theme.accent : theme.muted
                                wrapMode: Text.WordWrap
                            }
                        }

                        // Registration Status Chip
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

                // ── Primary Action Area ───────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: Style.dp(24)
                    Layout.rightMargin: Style.dp(24)
                    implicitHeight: actionCol.implicitHeight + Style.dp(40)
                    radius: Math.min(6, theme.radius)
                    color: theme.panel
                    border.width: 1
                    border.color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)

                    ColumnLayout {
                        id: actionCol
                        anchors.centerIn: parent
                        spacing: Style.dp(12)

                        Button {
                            id: mainActionBtn
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: Math.min(Style.dp(300), parent.width - Style.dp(40))
                            implicitHeight: Style.dp(52)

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
                            spacing: Style.dp(3)

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: Style.dp(8)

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

                // ── Mode Switcher Card ────────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: Style.dp(24)
                    Layout.rightMargin: Style.dp(24)
                    implicitHeight: modeCol.implicitHeight + Style.dp(28)
                    radius: Math.min(6, theme.radius)
                    color: theme.panel
                    border.width: 1
                    border.color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)

                    ColumnLayout {
                        id: modeCol
                        anchors.fill: parent
                        anchors.margins: Style.dp(16)
                        spacing: Style.dp(12)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Style.dp(10)

                            Text {
                                text: qsTr("Mode:")
                                font.pixelSize: Style.fs(13)
                                font.bold: true
                                color: theme.muted
                            }

                            Chip {
                                label: (backend && backend.currentMode) ? backend.currentMode.toUpperCase() : "WARP"
                                tint: theme.accent
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: (backend && backend.isConnected) ? ("● " + qsTr("Active"))
                                    : ((backend && backend.isConnecting) ? ("● " + qsTr("Connecting..."))
                                    : ((backend && backend.isServiceActive) ? ("○ " + qsTr("Standby")) : ("○ " + qsTr("Offline"))))
                                font.pixelSize: Style.fs(12)
                                color: (backend && backend.isConnected) ? theme.green
                                     : ((backend && backend.isTransitioning) ? theme.yellow : theme.muted)
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: backend ? backend.modeDescription : ""
                            font.pixelSize: Style.fs(12)
                            color: theme.foreground
                            wrapMode: Text.WordWrap
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: Style.dp(8)

                            Repeater {
                                model: backend ? backend.availableModes : []

                                ChoiceButton {
                                    text: modelData.toUpperCase()
                                    active: (backend ? backend.currentMode : "") === modelData
                                    onClicked: {
                                        if (backend) {
                                            backend.setMode(modelData)
                                            toast.show(qsTr("Mode set to: %1").arg(modelData.toUpperCase()))
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── Daemon Service Management ─────────────────────────────
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Style.dp(24)
                    Layout.rightMargin: Style.dp(24)
                    spacing: Style.dp(10)

                    FlatButton {
                        text: qsTr("Start Service")
                        enabled: !(backend && backend.isServiceActive)
                        onClicked: if (backend) backend.startService()
                    }

                    FlatButton {
                        text: qsTr("Stop Service")
                        danger: true
                        enabled: (backend && (backend.isServiceActive || backend.isTaskbarActive))
                        onClicked: if (backend) backend.stopService()
                    }

                    FlatButton {
                        text: qsTr("Register Client")
                        onClicked: if (backend) backend.registerWarp()
                    }

                    Item { Layout.fillWidth: true }

                    BusyIndicator {
                        running: backend ? backend.isBusy : false
                        implicitWidth: Style.dp(26)
                        implicitHeight: Style.dp(26)
                    }
                }

                Item { Layout.preferredHeight: Style.dp(8) }
            }
        }

        // ── 3. Bottom Status Bar (Pinned, ledger-app style) ────────────────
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
                anchors.leftMargin: Style.dp(24)
                anchors.rightMargin: Style.dp(24)
                spacing: Style.dp(12)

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
                    text: "warpman v1.1.3"
                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.25)
                    font.pixelSize: Style.fs(10)
                }
            }
        }
    }

    // ── Toast Banner ──────────────────────────────────────────────────────
    NotificationBanner {
        id: toast
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Style.dp(44)
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Style.dp(24)
        anchors.rightMargin: Style.dp(24)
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
            width: Math.min(Style.dp(520), parent.width - Style.dp(40))
            height: Math.min(sudoGateCol.implicitHeight + Style.dp(48), parent.height - Style.dp(40))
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
                    spacing: Style.dp(16)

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
                        spacing: Style.dp(8)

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
                        spacing: Style.dp(8)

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
            width: Math.min(Style.dp(520), parent.width - Style.dp(40))
            height: Math.min(installCol.implicitHeight + Style.dp(48), parent.height - Style.dp(40))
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
                    spacing: Style.dp(16)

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
                            anchors.margins: Style.dp(8)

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
                        spacing: Style.dp(8)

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
            width: Math.min(Style.dp(480), parent.width - Style.dp(40))
            height: Math.min(serviceCol.implicitHeight + Style.dp(48), parent.height - Style.dp(40))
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
                    spacing: Style.dp(16)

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
                        spacing: Style.dp(8)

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
            width: Math.min(Style.dp(480), parent.width - Style.dp(40))
            height: Math.min(regCol.implicitHeight + Style.dp(48), parent.height - Style.dp(40))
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
                    spacing: Style.dp(16)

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
                        spacing: Style.dp(8)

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
