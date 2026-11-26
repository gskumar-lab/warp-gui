import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import Qt.labs.platform as Platform
import "Style.js" as Style

ApplicationWindow {
    id: window
    width: Style.dp(820)
    height: Style.dp(700)
    minimumWidth: Style.dp(680)
    minimumHeight: Style.dp(540)
    visible: true
    title: qsTr("Cloudflare WARP Manager")
    color: theme ? theme.darkerBackground : "#0c0c10"

    Material.theme: (theme && theme.isDark) ? Material.Dark : Material.Light
    Material.accent: theme ? theme.accent : "#FFD60A"
    Material.roundedScale: (theme && theme.radius !== undefined) ? theme.radius : 0

    // Startup Checks
    Component.onCompleted: {
        if (backend) {
            backend.checkStartupState()
        }
    }

    // Helper to handle UI close (window close, Q keybind, dialog dismiss)
    function handleUiClose() {
        if (backend && backend.minimizeToTray) {
            window.hide()
            if (!backend.hasShownTrayTip) {
                backend.hasShownTrayTip = true
                backend.sendNotification(qsTr("Cloudflare WARP"), qsTr("Warpman running in system tray. Click tray icon to restore."))
            }
        } else {
            if (backend) {
                backend.shutdownAndQuit()
            } else {
                Qt.quit()
            }
        }
    }

    // Intercept Window Closing for Minimize to Tray
    onClosing: function(close) {
        close.accepted = false
        handleUiClose()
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
                    window.show()
                    window.raise()
                    window.requestActivate()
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
                if (window.visible) {
                    window.hide()
                } else {
                    window.show()
                    window.raise()
                    window.requestActivate()
                }
            }
        }
    }

    // Connect Backend Signals to Interactive Modals & Toasts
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

    // Guard keyboard shortcuts when typing in input fields or inside modal dialogs
    property bool textInputFocused: {
        var item = window.activeFocusItem
        return item instanceof TextInput || item instanceof TextEdit
    }
    property bool shortcutBlocked: textInputFocused || helpOverlay.overlayVisible || sudoGateDialog.visible || installDialog.visible || serviceDialog.visible || registrationDialog.visible

    // Keyboard Shortcuts
    Shortcut {
        sequence: "Space"
        context: Qt.ApplicationShortcut
        enabled: !window.shortcutBlocked
        onActivated: if (backend) backend.toggleWarp()
    }

    Shortcut {
        sequence: "Q"
        context: Qt.ApplicationShortcut
        enabled: !window.shortcutBlocked
        onActivated: handleUiClose()
    }

    Shortcut {
        sequence: "?"
        context: Qt.ApplicationShortcut
        enabled: !window.textInputFocused
        onActivated: helpOverlay.overlayVisible = !helpOverlay.overlayVisible
    }

    Shortcut {
        sequence: "R"
        context: Qt.ApplicationShortcut
        enabled: !window.shortcutBlocked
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
        enabled: !window.shortcutBlocked
        onActivated: if (backend) backend.connectWarp()
    }

    Shortcut {
        sequence: "D"
        context: Qt.ApplicationShortcut
        enabled: !window.shortcutBlocked
        onActivated: if (backend) backend.disconnectWarp()
    }

    // Universal Font Scaling Shortcuts (Ctrl + / Ctrl - / Ctrl 0)
    Shortcut {
        sequence: "Ctrl++"
        context: Qt.ApplicationShortcut
        onActivated: {
            if (theme) theme.increaseFont()
            toast.show(qsTr("UI Text Size: %1%").arg(theme ? theme.fontScalePercent : 100))
        }
    }
    Shortcut {
        sequence: "Ctrl+="
        context: Qt.ApplicationShortcut
        onActivated: {
            if (theme) theme.increaseFont()
            toast.show(qsTr("UI Text Size: %1%").arg(theme ? theme.fontScalePercent : 100))
        }
    }
    Shortcut {
        sequence: "Ctrl+-"
        context: Qt.ApplicationShortcut
        onActivated: {
            if (theme) theme.decreaseFont()
            toast.show(qsTr("UI Text Size: %1%").arg(theme ? theme.fontScalePercent : 100))
        }
    }
    Shortcut {
        sequence: "Ctrl+0"
        context: Qt.ApplicationShortcut
        onActivated: {
            if (theme) theme.resetFont()
            toast.show(qsTr("UI Text Size reset: 100%"))
        }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        onActivated: {
            if (helpOverlay.overlayVisible) helpOverlay.overlayVisible = false;
            if (sudoGateDialog.visible) backend.dismissSudoGate();
            if (serviceDialog.visible) serviceDialog.visible = false;
            if (registrationDialog.visible) registrationDialog.visible = false;
            if (installDialog.visible && backend && backend.isInstalled) installDialog.visible = false;
        }
    }

    // ── Root Column Layout: Pinned Header + Scrollable Body + Pinned Footer ─────
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.padBase()
        spacing: Style.padMD()

        // ── 1. Top Navigation / Header Bar (Pinned) ───────────────────────────
        Rectangle {
            id: headerBar
            Layout.fillWidth: true
            implicitHeight: Math.max(Style.dp(56), headerRow.implicitHeight + Style.padSM() * 2)
            radius: Math.min(6, (theme ? theme.radius : 0))
            color: theme ? theme.darkBackground : "#121218"
            border.color: theme ? theme.border : "#45475a"
            border.width: 1

            RowLayout {
                id: headerRow
                anchors.fill: parent
                anchors.leftMargin: Style.padBase()
                anchors.rightMargin: Style.padBase()
                spacing: Style.padMD()

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: "⚡ " + qsTr("Cloudflare WARP Manager")
                    font.pixelSize: Style.fs(18)
                    font.bold: true
                    color: theme ? theme.foreground : "#cdd6f4"
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                // Minimize to Tray Checkbox
                CheckBox {
                    id: trayCheckBox
                    Layout.alignment: Qt.AlignVCenter
                    text: qsTr("Minimize to Tray")
                    checked: backend ? backend.minimizeToTray : true
                    font.pixelSize: Style.fs(12)
                    Material.accent: theme ? theme.accent : "#FFD60A"
                    onToggled: if (backend) backend.minimizeToTray = checked
                }

                // Elevated Permissions Badge / Action
                RowLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Style.padXS()

                    Chip {
                        Layout.alignment: Qt.AlignVCenter
                        text: (backend && backend.isElevated) ? "🛡️ " + qsTr("Elevated") : "⚠️ " + qsTr("Unprivileged")
                        active: backend ? backend.isElevated : false
                    }

                    FlatButton {
                        Layout.alignment: Qt.AlignVCenter
                        visible: !(backend && backend.isElevated)
                        text: qsTr("Authorize")
                        font.pixelSize: Style.fs(12)
                        implicitHeight: Style.dp(28)
                        onClicked: {
                            sudoGateDialog.visible = true
                            sudoPasswordField.forceActiveFocus()
                        }
                    }
                }

                FlatButton {
                    Layout.alignment: Qt.AlignVCenter
                    text: "↻ R"
                    implicitHeight: Style.dp(32)
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("R - Refresh Status")
                    onClicked: {
                        if (backend) {
                            backend.refreshStatus()
                            toast.show(qsTr("Status refreshed"))
                        }
                    }
                }

                FlatButton {
                    Layout.alignment: Qt.AlignVCenter
                    text: "? Help"
                    implicitHeight: Style.dp(32)
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("? - Toggle Help Cheat Sheet")
                    onClicked: helpOverlay.overlayVisible = !helpOverlay.overlayVisible
                }
            }
        }

        // ── 2. Scrollable Body Area (Never Clips When Zoomed) ─────────────────
        ScrollView {
            id: mainScrollView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            ColumnLayout {
                width: mainScrollView.availableWidth
                spacing: Style.padMD()

                // ── Connection Status Hero Card ───────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: heroRow.implicitHeight + Style.padLG() * 2
                    radius: Math.min(8, (theme ? theme.radius : 0))
                    color: theme ? theme.cardBackground : "#1e1e28"
                    border.color: (backend && backend.isConnected) ? (theme ? theme.green : "#a6e3a1")
                                : ((backend && backend.isTransitioning) ? (theme ? theme.yellow : "#f9e2af")
                                : ((backend && backend.isServiceActive) ? (theme ? theme.accent : "#FFD60A") : (theme ? theme.red : "#f38ba8")))
                    border.width: 1

                    RowLayout {
                        id: heroRow
                        anchors.fill: parent
                        anchors.leftMargin: Style.padLG()
                        anchors.rightMargin: Style.padLG()
                        spacing: Style.padBase()

                        // Animated breathing status indicator
                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: Style.dp(16)
                            height: Style.dp(16)
                            radius: Style.dp(8)
                            color: (backend && backend.isConnected) ? (theme ? theme.green : "#a6e3a1")
                                 : ((backend && backend.isTransitioning) ? (theme ? theme.yellow : "#f9e2af")
                                 : ((backend && backend.isServiceActive) ? (theme ? theme.accent : "#FFD60A") : (theme ? theme.red : "#f38ba8")))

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
                            spacing: Style.padXXS()

                            Text {
                                Layout.fillWidth: true
                                text: (backend && backend.isConnecting) ? qsTr("Connecting...")
                                    : ((backend && backend.isDisconnecting) ? qsTr("Disconnecting...")
                                    : ((backend && backend.isConnected) ? qsTr("Connected")
                                    : ((backend && backend.isServiceActive) ? qsTr("Disconnected")
                                    : qsTr("Service Stopped"))))
                                font.pixelSize: Style.fs(18)
                                font.bold: true
                                color: theme ? theme.foreground : "#cdd6f4"
                            }

                            Text {
                                Layout.fillWidth: true
                                text: (backend && backend.isConnecting) ? qsTr("Negotiating secure cryptographic tunnel...")
                                    : ((backend && backend.isDisconnecting) ? qsTr("Restoring standard network routing...")
                                    : ((backend && backend.isConnected) ? qsTr("Traffic is encrypted and routed via Cloudflare edge")
                                    : (backend ? backend.statusText : "")))
                                font.pixelSize: Style.fs(12)
                                color: (backend && backend.isTransitioning) ? (theme ? theme.accent : "#FFD60A") : (theme ? theme.muted : "#6c7086")
                                wrapMode: Text.WordWrap
                            }
                        }

                        // Registration Status Chip
                        Chip {
                            Layout.alignment: Qt.AlignVCenter
                            text: (backend && backend.isRegistered) ? "✓ " + qsTr("Registered") : "! " + qsTr("Missing Registration")
                            active: backend ? backend.isRegistered : false
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: !(backend && backend.isRegistered) ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (backend && !backend.isRegistered) {
                                        registrationDialog.visible = true
                                    }
                                }
                            }
                        }
                    }
                }

                // ── Current Mode Details Card ─────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: modeCol.implicitHeight + Style.padMD() * 2
                    radius: Math.min(6, (theme ? theme.radius : 0))
                    color: theme ? theme.cardBackground : "#1e1e28"
                    border.color: theme ? theme.border : "#45475a"
                    border.width: 1

                    ColumnLayout {
                        id: modeCol
                        anchors.fill: parent
                        anchors.margins: Style.padMD()
                        spacing: Style.padXS()

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Style.padSM()

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "🌐 " + qsTr("Current Mode") + ":"
                                font.pixelSize: Style.fs(13)
                                font.bold: true
                                color: theme ? theme.muted : "#6c7086"
                            }

                            Chip {
                                Layout.alignment: Qt.AlignVCenter
                                text: (backend && backend.currentMode) ? backend.currentMode.toUpperCase() : "WARP"
                                active: true
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: (backend && backend.isConnected) ? "🟢 " + qsTr("Active Tunnel")
                                    : ((backend && backend.isConnecting) ? "🟡 " + qsTr("Connecting Tunnel...")
                                    : ((backend && backend.isDisconnecting) ? "⚪ " + qsTr("Disconnecting...")
                                    : ((backend && backend.isServiceActive) ? "⚪ " + qsTr("Standby") : "🔴 " + qsTr("Service Offline"))))
                                font.pixelSize: Style.fs(12)
                                font.bold: true
                                color: (backend && backend.isConnected) ? (theme ? theme.green : "#a6e3a1")
                                     : ((backend && backend.isTransitioning) ? (theme ? theme.yellow : "#f9e2af") : (theme ? theme.muted : "#6c7086"))
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: backend ? backend.modeDescription : ""
                            font.pixelSize: Style.fs(12)
                            color: theme ? theme.foreground : "#cdd6f4"
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                // ── Primary Connection Action Area ────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: actionCol.implicitHeight + Style.padXL() * 2
                    radius: Math.min(8, (theme ? theme.radius : 0))
                    color: theme ? theme.cardBackground : "#1e1e28"
                    border.color: theme ? theme.border : "#45475a"
                    border.width: 1

                    ColumnLayout {
                        id: actionCol
                        anchors.centerIn: parent
                        spacing: Style.padMD()

                        // Large Accent Action Button
                        Button {
                            id: primaryToggleBtn
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: Math.min(Style.dp(320), parent.width - Style.dp(40))
                            implicitHeight: Style.dp(60)

                            property bool danger: (backend && backend.isConnected)

                            contentItem: Text {
                                text: backend ? backend.buttonText : qsTr("Connect")
                                font.pixelSize: Style.fs(20)
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                color: primaryToggleBtn.danger ? "#ffffff"
                                     : ((backend && backend.isTransitioning) ? "#000000" : (theme ? theme.accentForeground : "#000000"))
                            }

                            background: Rectangle {
                                radius: Math.min(6, (theme ? theme.radius : 0))
                                color: primaryToggleBtn.danger ? (theme ? theme.red : "#f38ba8")
                                     : ((backend && backend.isTransitioning) ? (theme ? theme.yellow : "#f9e2af") : (theme ? theme.accent : "#FFD60A"))
                                opacity: primaryToggleBtn.enabled ? (primaryToggleBtn.pressed ? 0.78 : primaryToggleBtn.hovered ? 0.90 : 1.0) : 0.40

                                Behavior on opacity {
                                    NumberAnimation { duration: 100 }
                                }
                                Behavior on color {
                                    ColorAnimation { duration: 150 }
                                }
                            }

                            onClicked: if (backend) backend.toggleWarp()
                        }

                        // Dynamic Status Display below Button
                        ColumnLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: Style.padXS()

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: Style.padSM()

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    width: Style.dp(10)
                                    height: Style.dp(10)
                                    radius: Style.dp(5)
                                    color: (backend && backend.isConnected) ? (theme ? theme.green : "#a6e3a1")
                                         : ((backend && backend.isTransitioning) ? (theme ? theme.yellow : "#f9e2af")
                                         : ((backend && backend.isServiceActive) ? (theme ? theme.muted : "#6c7086") : (theme ? theme.red : "#f38ba8")))

                                    SequentialAnimation on opacity {
                                        running: backend ? backend.isTransitioning : false
                                        loops: Animation.Infinite
                                        NumberAnimation { from: 1.0; to: 0.2; duration: 500; easing.type: Easing.InOutQuad }
                                        NumberAnimation { from: 0.2; to: 1.0; duration: 500; easing.type: Easing.InOutQuad }
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: (backend && backend.isConnecting) ? qsTr("Status: Connecting to Cloudflare WARP...")
                                        : ((backend && backend.isDisconnecting) ? qsTr("Status: Disconnecting from tunnel...")
                                        : ((backend && backend.isBusy) ? (backend.lastMessage.length > 0 ? qsTr("Status: ") + backend.lastMessage : qsTr("Status: Waiting..."))
                                        : ((backend && backend.isConnected) ? qsTr("Status: Connected (Tunnel Active)")
                                        : ((backend && backend.isServiceActive) ? qsTr("Status: Disconnected (Ready to connect)")
                                        : qsTr("Status: Service stopped")))))
                                    font.pixelSize: Style.fs(13)
                                    font.weight: Font.Medium
                                    color: (backend && backend.isConnected) ? (theme ? theme.green : "#a6e3a1")
                                         : ((backend && backend.isTransitioning) ? (theme ? theme.yellow : "#f9e2af") : (theme ? theme.muted : "#6c7086"))
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: qsTr("Press Space or click button to toggle")
                                font.pixelSize: Style.fs(11)
                                color: theme ? theme.muted : "#6c7086"
                            }
                        }
                    }
                }

                // ── Mode Switching Selector ───────────────────────────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Style.padXS()

                    Text {
                        text: qsTr("Change Mode")
                        font.pixelSize: Style.fs(13)
                        font.bold: true
                        color: theme ? theme.foreground : "#cdd6f4"
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: Style.padSM()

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

                // ── Management Controls ───────────────────────────────────────
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Style.padSM()

                    FlatButton {
                        Layout.alignment: Qt.AlignVCenter
                        text: qsTr("Start Service")
                        enabled: !(backend && backend.isServiceActive)
                        onClicked: if (backend) backend.startService()
                    }

                    FlatButton {
                        Layout.alignment: Qt.AlignVCenter
                        text: qsTr("Stop Service")
                        danger: true
                        enabled: (backend && (backend.isServiceActive || backend.isTaskbarActive))
                        onClicked: if (backend) backend.stopService()
                    }

                    FlatButton {
                        Layout.alignment: Qt.AlignVCenter
                        text: qsTr("Register Client")
                        onClicked: if (backend) backend.registerWarp()
                    }

                    Item { Layout.fillWidth: true }

                    BusyIndicator {
                        Layout.alignment: Qt.AlignVCenter
                        running: backend ? backend.isBusy : false
                        implicitWidth: Style.dp(28)
                        implicitHeight: Style.dp(28)
                        Material.accent: theme ? theme.accent : "#FFD60A"
                    }
                }

                Item { Layout.preferredHeight: Style.padXXS() }
            }
        }

        // ── 3. Bottom Info Bar (Pinned) ───────────────────────────────────────
        Rectangle {
            id: bottomBar
            Layout.fillWidth: true
            height: Style.dp(34)
            radius: Math.min(4, (theme ? theme.radius : 0))
            color: theme ? theme.darkBackground : "#121218"
            border.color: theme ? theme.border : "#45475a"
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Style.padMD()
                anchors.rightMargin: Style.padMD()

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.fillWidth: true
                    text: (backend && backend.lastMessage.length > 0) ? backend.lastMessage : qsTr("Ready")
                    font.pixelSize: Style.fs(11)
                    color: theme ? theme.muted : "#6c7086"
                    elide: Text.ElideRight
                }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: "warpman v1.1.3"
                    font.pixelSize: Style.fs(11)
                    color: theme ? theme.muted : "#6c7086"
                }
            }
        }
    }

    // ── Floating In-App Toast Notification ────────────────────────────────────
    NotificationBanner {
        id: toast
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Style.dp(48)
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Style.padBase()
        anchors.rightMargin: Style.padBase()
    }

    // ── Keyboard Shortcuts Cheat Sheet Modal Overlay ─────────────────────────
    HelpOverlay {
        id: helpOverlay
        anchors.fill: parent
        onDismissed: helpOverlay.overlayVisible = false
    }

    // ── Modal Dialog: Sudo Elevation Gate ─────────────────────────────────────
    Rectangle {
        id: sudoGateDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.75)
        visible: false

        MouseArea {
            anchors.fill: parent
            onClicked: {
                sudoGateDialog.visible = false
                if (backend) backend.dismissSudoGate()
            }
        }

        Rectangle {
            width: Math.min(Style.dp(520), parent.width - Style.dp(32))
            height: Math.min(sudoGateCol.implicitHeight + Style.padXL() * 2, parent.height - Style.dp(32))
            anchors.centerIn: parent
            radius: Math.min(8, (theme ? theme.radius : 0))
            color: theme ? theme.cardBackground : "#1e1e28"
            border.color: theme ? theme.border : "#45475a"
            border.width: 1

            MouseArea { anchors.fill: parent; onClicked: {} }

            ScrollView {
                id: sudoScroll
                anchors.fill: parent
                anchors.margins: Style.padXL()
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                    id: sudoGateCol
                    width: sudoScroll.availableWidth
                    spacing: Style.padBase()

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "🔒 " + qsTr("Administrative Authorization Required")
                            font.pixelSize: Style.fs(16)
                            font.bold: true
                            color: theme ? theme.foreground : "#cdd6f4"
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                        }
                        ToolButton {
                            Layout.alignment: Qt.AlignVCenter
                            text: "✕"
                            Material.theme: (theme && theme.isDark) ? Material.Dark : Material.Light
                            onClicked: {
                                sudoGateDialog.visible = false
                                if (backend) backend.dismissSudoGate()
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Warpman requires authorization to manage the warp-svc daemon. Use the System Dialog (Polkit) for one-click setup, or enter your sudo password below:")
                        font.pixelSize: Style.fs(13)
                        color: theme ? theme.foreground : "#cdd6f4"
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Style.padSM()

                        Field {
                            id: sudoPasswordField
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            placeholderText: qsTr("Enter sudo password...")
                            echoMode: TextInput.Password
                            font.pixelSize: Style.fs(13)
                            focus: true
                            onAccepted: {
                                if (text.length > 0 && backend) {
                                    if (backend.authenticateSudo(text)) {
                                        sudoGateDialog.visible = false
                                    }
                                }
                            }
                        }

                        AccentButton {
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Authorize")
                            enabled: sudoPasswordField.text.length > 0 && !(backend ? backend.isBusy : false)
                            onClicked: {
                                if (backend && backend.authenticateSudo(sudoPasswordField.text)) {
                                    sudoGateDialog.visible = false
                                }
                            }
                        }
                    }

                    Text {
                        visible: backend ? backend.sudoAuthFailed : false
                        Layout.fillWidth: true
                        text: "❌ " + ((backend && backend.lastAuthError.length > 0) ? backend.lastAuthError : qsTr("Authentication failed. Please check password or use System Prompt."))
                        font.pixelSize: Style.fs(12)
                        color: theme ? theme.red : "#f38ba8"
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Style.padSM()

                        FlatButton {
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Run Unprivileged")
                            onClicked: {
                                sudoPasswordField.text = ""
                                sudoGateDialog.visible = false
                                if (backend) backend.dismissSudoGate()
                            }
                        }

                        Item { Layout.fillWidth: true }

                        AccentButton {
                            Layout.alignment: Qt.AlignVCenter
                            text: "🛡️ " + qsTr("System Dialog (Polkit)")
                            onClicked: {
                                sudoPasswordField.text = ""
                                if (backend && backend.requestPolkitAuthorization()) {
                                    sudoGateDialog.visible = false
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Modal Dialog: WARP Not Installed ──────────────────────────────────────
    Rectangle {
        id: installDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.75)
        visible: false

        Rectangle {
            width: Math.min(Style.dp(520), parent.width - Style.dp(32))
            height: Math.min(installCol.implicitHeight + Style.padXL() * 2, parent.height - Style.dp(32))
            anchors.centerIn: parent
            radius: Math.min(8, (theme ? theme.radius : 0))
            color: theme ? theme.cardBackground : "#1e1e28"
            border.color: (backend && backend.installFailed) ? (theme ? theme.red : "#f38ba8") : (theme ? theme.accent : "#FFD60A")
            border.width: 1

            ScrollView {
                id: installScroll
                anchors.fill: parent
                anchors.margins: Style.padXL()
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                    id: installCol
                    width: installScroll.availableWidth
                    spacing: Style.padBase()

                    Text {
                        text: (backend && backend.installFailed) ? "❌ " + qsTr("WARP Installation Failed") : "📦 " + qsTr("Cloudflare WARP Not Installed")
                        font.pixelSize: Style.fs(18)
                        font.bold: true
                        color: theme ? theme.foreground : "#cdd6f4"
                    }

                    Text {
                        Layout.fillWidth: true
                        text: (backend && backend.installFailed)
                            ? qsTr("Automatic installation could not be completed. Please install Cloudflare WARP manually by running the command below in your terminal:")
                            : qsTr("Cloudflare WARP (warp-cli) is not installed on this machine. Cloudflare WARP is required for Warpman to function.")
                        font.pixelSize: Style.fs(13)
                        color: theme ? theme.foreground : "#cdd6f4"
                        wrapMode: Text.WordWrap
                    }

                    // Command Box if installation failed
                    Rectangle {
                        visible: backend ? backend.installFailed : false
                        Layout.fillWidth: true
                        implicitHeight: Style.dp(44)
                        radius: Math.min(4, (theme ? theme.radius : 0))
                        color: theme ? theme.darkerBackground : "#0c0c10"
                        border.color: theme ? theme.border : "#45475a"
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: Style.padSM()

                            Text {
                                Layout.fillWidth: true
                                text: backend ? backend.suggestedInstallCommand : ""
                                font.family: "monospace"
                                font.pixelSize: Style.fs(12)
                                color: theme ? theme.accent : "#FFD60A"
                                wrapMode: Text.WrapAnywhere
                            }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: Style.padSM()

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

    // ── Modal Dialog: Service Not Running Prompt ──────────────────────────────
    Rectangle {
        id: serviceDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.75)
        visible: false

        Rectangle {
            width: Math.min(Style.dp(480), parent.width - Style.dp(32))
            height: Math.min(serviceCol.implicitHeight + Style.padXL() * 2, parent.height - Style.dp(32))
            anchors.centerIn: parent
            radius: Math.min(8, (theme ? theme.radius : 0))
            color: theme ? theme.cardBackground : "#1e1e28"
            border.color: theme ? theme.accent : "#FFD60A"
            border.width: 1

            ScrollView {
                id: serviceScroll
                anchors.fill: parent
                anchors.margins: Style.padXL()
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                    id: serviceCol
                    width: serviceScroll.availableWidth
                    spacing: Style.padBase()

                    Text {
                        text: "⚙️ " + qsTr("WARP Service Not Running")
                        font.pixelSize: Style.fs(18)
                        font.bold: true
                        color: theme ? theme.foreground : "#cdd6f4"
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("The Cloudflare WARP background service (warp-svc) is currently stopped. Would you like to start it now to enable VPN and status monitoring?")
                        font.pixelSize: Style.fs(13)
                        color: theme ? theme.foreground : "#cdd6f4"
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: Style.padSM()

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

    // ── Modal Dialog: Missing Registration Prompt ─────────────────────────────
    Rectangle {
        id: registrationDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.75)
        visible: false

        Rectangle {
            width: Math.min(Style.dp(480), parent.width - Style.dp(32))
            height: Math.min(regCol.implicitHeight + Style.padXL() * 2, parent.height - Style.dp(32))
            anchors.centerIn: parent
            radius: Math.min(8, (theme ? theme.radius : 0))
            color: theme ? theme.cardBackground : "#1e1e28"
            border.color: theme ? theme.accent : "#FFD60A"
            border.width: 1

            ScrollView {
                id: regScroll
                anchors.fill: parent
                anchors.margins: Style.padXL()
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                    id: regCol
                    width: regScroll.availableWidth
                    spacing: Style.padBase()

                    Text {
                        text: "📝 " + qsTr("WARP Registration Required")
                        font.pixelSize: Style.fs(18)
                        font.bold: true
                        color: theme ? theme.foreground : "#cdd6f4"
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Missing client registration detected (warp-cli registration show). Would you like to create a new registration now? (Terms of Service will be accepted automatically).")
                        font.pixelSize: Style.fs(13)
                        color: theme ? theme.foreground : "#cdd6f4"
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: Style.padSM()

                        FlatButton {
                            text: qsTr("Later")
                            onClicked: registrationDialog.visible = false
                        }

                        AccentButton {
                            text: qsTr("Create Registration")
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
