import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import Qt.labs.platform as Platform

ApplicationWindow {
    id: window
    width: 780
    height: 680
    minimumWidth: 680
    minimumHeight: 580
    visible: true
    title: qsTr("Cloudflare WARP Manager")
    color: "#111215"

    Material.theme: Material.Dark
    Material.accent: (theme && theme.accent) ? theme.accent : "#FFD60A"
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

    // Connect Backend Signals to Interactive Modals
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
    }

    // Keyboard Shortcuts
    Shortcut { sequence: "Space"; context: Qt.ApplicationShortcut; onActivated: if (backend) backend.toggleWarp() }
    Shortcut { sequence: "Q"; context: Qt.ApplicationShortcut; onActivated: handleUiClose() }
    Shortcut { sequence: "?"; context: Qt.ApplicationShortcut; onActivated: helpOverlay.visible = !helpOverlay.visible }
    Shortcut { sequence: "R"; context: Qt.ApplicationShortcut; onActivated: if (backend) backend.refreshStatus() }
    Shortcut { sequence: "C"; context: Qt.ApplicationShortcut; onActivated: if (backend) backend.connectWarp() }
    Shortcut { sequence: "D"; context: Qt.ApplicationShortcut; onActivated: if (backend) backend.disconnectWarp() }
    Shortcut { sequence: "Escape"; context: Qt.ApplicationShortcut; onActivated: { 
        if (helpOverlay.visible) helpOverlay.visible = false;
        if (sudoGateDialog.visible) backend.dismissSudoGate();
        if (serviceDialog.visible) serviceDialog.visible = false;
        if (registrationDialog.visible) registrationDialog.visible = false;
        if (installDialog.visible && backend && backend.isInstalled) installDialog.visible = false;
    } }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 16

        // Top Navigation & Settings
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

            // Minimize to Tray Checkbox
            CheckBox {
                id: trayCheckBox
                text: qsTr("Minimize to Tray")
                checked: backend ? backend.minimizeToTray : true
                font.pixelSize: 12
                onToggled: if (backend) backend.minimizeToTray = checked
            }

            // Elevated Permissions Badge / Action
            Rectangle {
                Layout.preferredHeight: 32
                Layout.preferredWidth: elevationRow.implicitWidth + 16
                radius: Math.max(4, (theme ? theme.radius : 0))
                color: (backend && backend.isElevated) ? "#143020" : "#382210"
                border.color: (backend && backend.isElevated) ? "#34C759" : "#FF9F0A"
                border.width: 1

                RowLayout {
                    id: elevationRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: (backend && backend.isElevated) ? "🛡️ Elevated" : "⚠️ Unprivileged"
                        font.pixelSize: 12
                        font.bold: true
                        color: (backend && backend.isElevated) ? "#34C759" : "#FF9F0A"
                    }

                    Button {
                        visible: !(backend && backend.isElevated)
                        text: "Authorize"
                        flat: true
                        font.pixelSize: 11
                        Layout.preferredHeight: 22
                        onClicked: {
                            sudoGateDialog.visible = true
                            sudoPasswordField.forceActiveFocus()
                        }
                    }
                }
            }

            Button {
                text: "↻ R"
                ToolTip.visible: hovered
                ToolTip.text: qsTr("R - Refresh Status")
                onClicked: if (backend) backend.refreshStatus()
            }

            Button {
                text: "? Help"
                ToolTip.visible: hovered
                ToolTip.text: qsTr("? - Toggle Help")
                onClicked: helpOverlay.visible = !helpOverlay.visible
            }
        }

        // Connection Status Banner
        Rectangle {
            Layout.fillWidth: true
            height: 74
            radius: Math.max(6, (theme ? theme.radius : 0))
            color: "#181A22"
            border.color: (backend && backend.isConnected) ? "#34C759"
                        : ((backend && backend.isTransitioning) ? "#FFD60A"
                        : ((backend && backend.isServiceActive) ? "#FF9F0A" : "#FF453A"))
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
                    color: (backend && backend.isConnected) ? "#34C759"
                         : ((backend && backend.isTransitioning) ? "#FFD60A"
                         : ((backend && backend.isServiceActive) ? "#FF9F0A" : "#FF453A"))

                    // Subtle breathing pulse animation during connection transitions
                    SequentialAnimation on opacity {
                        running: backend ? backend.isTransitioning : false
                        loops: Animation.Infinite
                        NumberAnimation { from: 1.0; to: 0.3; duration: 600; easing.type: Easing.InOutQuad }
                        NumberAnimation { from: 0.3; to: 1.0; duration: 600; easing.type: Easing.InOutQuad }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: (backend && backend.isConnecting) ? qsTr("Connecting...")
                            : ((backend && backend.isDisconnecting) ? qsTr("Disconnecting...")
                            : ((backend && backend.isConnected) ? qsTr("Connected")
                            : ((backend && backend.isServiceActive) ? qsTr("Disconnected")
                            : qsTr("Service Stopped"))))
                        font.pixelSize: 16
                        font.bold: true
                        color: "#FFFFFF"
                    }

                    Text {
                        text: (backend && backend.isConnecting) ? qsTr("Negotiating secure cryptographic tunnel...")
                            : ((backend && backend.isDisconnecting) ? qsTr("Restoring standard network routing...")
                            : ((backend && backend.isConnected) ? qsTr("Traffic is encrypted and routed via Cloudflare edge")
                            : (backend ? backend.statusText : "")))
                        font.pixelSize: 12
                        color: (backend && backend.isTransitioning) ? "#FFD60A" : "#9AA0A6"
                    }
                }

                // Registration Status Chip
                Rectangle {
                    Layout.preferredHeight: 28
                    Layout.preferredWidth: regStatusText.implicitWidth + 18
                    radius: 14
                    color: (backend && backend.isRegistered) ? "#16281E" : "#321616"
                    border.color: (backend && backend.isRegistered) ? "#34C759" : "#FF453A"
                    border.width: 1

                    Text {
                        id: regStatusText
                        anchors.centerIn: parent
                        text: (backend && backend.isRegistered) ? "✓ Registered" : "! Missing Registration"
                        font.pixelSize: 11
                        font.bold: true
                        color: (backend && backend.isRegistered) ? "#34C759" : "#FF453A"
                    }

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

        // Dedicated Current Mode Status Card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 88
            radius: Math.max(6, (theme ? theme.radius : 0))
            color: "#161820"
            border.color: "#282C37"
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "🌐 " + qsTr("Current Mode") + ":"
                        font.pixelSize: 13
                        font.bold: true
                        color: "#A0A8B5"
                    }

                    Rectangle {
                        Layout.preferredHeight: 26
                        Layout.preferredWidth: currentModeBadgeText.implicitWidth + 18
                        radius: 4
                        color: (theme && theme.accent) ? theme.accent : "#FFD60A"
                        
                        Text {
                            id: currentModeBadgeText
                            anchors.centerIn: parent
                            text: (backend && backend.currentMode) ? backend.currentMode.toUpperCase() : "WARP"
                            font.pixelSize: 12
                            font.bold: true
                            color: (theme && theme.accentForeground) ? theme.accentForeground : "black"
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: (backend && backend.isConnected) ? "🟢 Active Tunnel"
                            : ((backend && backend.isConnecting) ? "🟡 Connecting Tunnel..."
                            : ((backend && backend.isDisconnecting) ? "⚪ Disconnecting..."
                            : ((backend && backend.isServiceActive) ? "⚪ Standby" : "🔴 Service Offline")))
                        font.pixelSize: 12
                        font.bold: true
                        color: (backend && backend.isConnected) ? "#34C759"
                             : ((backend && backend.isTransitioning) ? "#FFD60A" : "#808892")
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: backend ? backend.modeDescription : ""
                    font.pixelSize: 12
                    color: "#B4BCC8"
                    wrapMode: Text.WordWrap
                }
            }
        }

        // Primary Connection Action Area
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.max(8, (theme ? theme.radius : 0))
            color: "#181A22"

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 14

                Button {
                    id: primaryToggleBtn
                    Layout.preferredWidth: 280
                    Layout.preferredHeight: 64
                    highlighted: true
                    Material.accent: (backend && backend.isConnected) ? "#FF453A"
                                   : ((backend && backend.isTransitioning) ? "#FF9F0A"
                                   : ((theme && theme.accent) ? theme.accent : "#FFD60A"))

                    contentItem: Text {
                        text: backend ? backend.buttonText : qsTr("Connect")
                        font.pixelSize: 18
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: (backend && backend.isConnected) ? "white"
                             : ((backend && backend.isTransitioning) ? "black"
                             : ((theme && theme.accentForeground) ? theme.accentForeground : "black"))
                    }

                    onClicked: if (backend) backend.toggleWarp()
                }

                // Dynamic Status Display below the Button
                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 5

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8

                        Rectangle {
                            width: 10
                            height: 10
                            radius: 5
                            color: (backend && backend.isConnected) ? "#34C759"
                                 : ((backend && backend.isTransitioning) ? "#FFD60A"
                                 : ((backend && backend.isServiceActive) ? "#8E8E93" : "#FF453A"))

                            SequentialAnimation on opacity {
                                running: backend ? backend.isTransitioning : false
                                loops: Animation.Infinite
                                NumberAnimation { from: 1.0; to: 0.2; duration: 500; easing.type: Easing.InOutQuad }
                                NumberAnimation { from: 0.2; to: 1.0; duration: 500; easing.type: Easing.InOutQuad }
                            }
                        }

                        Text {
                            text: (backend && backend.isConnecting) ? qsTr("Status: Connecting to Cloudflare WARP...")
                                : ((backend && backend.isDisconnecting) ? qsTr("Status: Disconnecting from tunnel...")
                                : ((backend && backend.isBusy) ? (backend.lastMessage.length > 0 ? qsTr("Status: ") + backend.lastMessage : qsTr("Status: Waiting..."))
                                : ((backend && backend.isConnected) ? qsTr("Status: Connected (Tunnel Active)")
                                : ((backend && backend.isServiceActive) ? qsTr("Status: Disconnected (Ready to connect)")
                                : qsTr("Status: Service stopped")))))
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: (backend && backend.isConnected) ? "#34C759"
                                 : ((backend && backend.isTransitioning) ? "#FFD60A" : "#B0B8C4")
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Press Space or click button to toggle")
                        font.pixelSize: 11
                        color: "#6E7682"
                    }
                }
            }
        }

        // Mode Switching Selector
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: qsTr("Change Mode")
                font.pixelSize: 13
                font.bold: true
                color: "#FFFFFF"
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: backend ? backend.availableModes : []

                    Button {
                        text: modelData
                        flat: (backend ? backend.currentMode : "") !== modelData
                        highlighted: (backend ? backend.currentMode : "") === modelData
                        onClicked: if (backend) backend.setMode(modelData)
                    }
                }
            }
        }

        // Management Controls
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Button {
                text: qsTr("Start Service")
                enabled: !(backend && backend.isServiceActive)
                onClicked: if (backend) backend.startService()
            }

            Button {
                text: qsTr("Stop Service")
                enabled: (backend && backend.isServiceActive)
                onClicked: if (backend) backend.stopService()
            }

            Button {
                text: qsTr("Register Client")
                onClicked: if (backend) backend.registerWarp()
            }

            Item { Layout.fillWidth: true }

            BusyIndicator {
                running: backend ? backend.isBusy : false
                implicitWidth: 30
                implicitHeight: 30
            }
        }

        // Bottom Info Bar
        Rectangle {
            Layout.fillWidth: true
            height: 30
            radius: 4
            color: "#0D0E12"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12

                Text {
                    Layout.fillWidth: true
                    text: (backend && backend.lastMessage.length > 0) ? backend.lastMessage : "Ready"
                    font.pixelSize: 11
                    color: "#A0A8B0"
                    elide: Text.ElideRight
                }

                Text {
                    text: "warpman v1.1.2"
                    font.pixelSize: 11
                    color: "#555D68"
                }
            }
        }
    }

    // Modal Dialog 0: Sudo Gate Authorization on App Opening
    Rectangle {
        id: sudoGateDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.85)
        visible: backend ? backend.sudoGateActive : false

        // Click outside the modal card to dismiss and continue unprivileged
        MouseArea {
            anchors.fill: parent
            onClicked: {
                sudoGateDialog.visible = false
                if (backend) backend.dismissSudoGate()
            }
        }

        Rectangle {
            width: 520
            height: 350
            anchors.centerIn: parent
            radius: Math.max(8, (theme ? theme.radius : 0))
            color: "#1E2028"
            border.color: (theme && theme.accent) ? theme.accent : "#FFD60A"
            border.width: 1

            // Prevent clicks inside modal from triggering background dismissal
            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: "🔒 " + qsTr("Administrative Authorization")
                        font.pixelSize: 18
                        font.bold: true
                        color: "#FFFFFF"
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        Layout.preferredHeight: 22
                        Layout.preferredWidth: 74
                        radius: 4
                        color: "#303440"
                        Text {
                            anchors.centerIn: parent
                            text: "Elevation"
                            font.pixelSize: 10
                            color: "#A0A8B5"
                        }
                    }

                    Button {
                        text: "✕"
                        flat: true
                        font.pixelSize: 14
                        Layout.preferredHeight: 24
                        Layout.preferredWidth: 24
                        onClicked: {
                            sudoGateDialog.visible = false
                            if (backend) backend.dismissSudoGate()
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Warpman requires authorization to manage the warp-svc daemon. Use the System Dialog (Polkit) for one-click setup, or enter your sudo password below:")
                    font.pixelSize: 13
                    color: "#C5CCD6"
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    TextField {
                        id: sudoPasswordField
                        Layout.fillWidth: true
                        placeholderText: qsTr("Enter sudo password...")
                        echoMode: TextInput.Password
                        font.pixelSize: 13
                        focus: true
                        onAccepted: {
                            if (text.length > 0) {
                                if (backend.authenticateSudo(text)) {
                                    sudoGateDialog.visible = false
                                }
                            }
                        }
                    }

                    Button {
                        text: qsTr("Authorize")
                        enabled: sudoPasswordField.text.length > 0 && !(backend ? backend.isBusy : false)
                        onClicked: {
                            if (backend.authenticateSudo(sudoPasswordField.text)) {
                                sudoGateDialog.visible = false
                            }
                        }
                    }
                }

                Text {
                    visible: backend ? backend.sudoAuthFailed : false
                    Layout.fillWidth: true
                    text: "❌ " + ((backend && backend.lastAuthError.length > 0) ? backend.lastAuthError : qsTr("Authentication failed. Please check password or use System Prompt."))
                    font.pixelSize: 12
                    color: "#FF453A"
                    wrapMode: Text.WordWrap
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Button {
                        text: qsTr("Run Unprivileged")
                        flat: true
                        onClicked: {
                            sudoPasswordField.text = ""
                            sudoGateDialog.visible = false
                            if (backend) backend.dismissSudoGate()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Button {
                        text: "🛡️ " + qsTr("System Dialog (Polkit)")
                        highlighted: true
                        Material.accent: (theme && theme.accent) ? theme.accent : "#FFD60A"
                        onClicked: {
                            sudoPasswordField.text = ""
                            if (backend.requestPolkitAuthorization()) {
                                sudoGateDialog.visible = false
                            }
                        }
                    }
                }
            }
        }
    }

    // Modal Dialog 1: Cloudflare WARP Not Installed (Highest Priority)
    Rectangle {
        id: installDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.8)
        visible: false

        Rectangle {
            width: 520
            height: (backend && backend.installFailed) ? 300 : 250
            anchors.centerIn: parent
            radius: Math.max(8, (theme ? theme.radius : 0))
            color: "#1F212A"
            border.color: (backend && backend.installFailed) ? "#FF453A" : ((theme && theme.accent) ? theme.accent : "#FFD60A")
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 14

                Text {
                    text: (backend && backend.installFailed) ? "❌ " + qsTr("WARP Installation Failed") : "📦 " + qsTr("Cloudflare WARP Not Installed")
                    font.pixelSize: 18
                    font.bold: true
                    color: "#FFFFFF"
                }

                Text {
                    Layout.fillWidth: true
                    text: (backend && backend.installFailed)
                        ? qsTr("Automatic installation could not be completed. Please install Cloudflare WARP manually by running the command below in your terminal:")
                        : qsTr("Cloudflare WARP (warp-cli) is not installed on this machine. Cloudflare WARP is required for Warpman to function.")
                    font.pixelSize: 13
                    color: "#C5CCD6"
                    wrapMode: Text.WordWrap
                }

                // Command Box if installation failed
                Rectangle {
                    visible: backend ? backend.installFailed : false
                    Layout.fillWidth: true
                    height: 40
                    radius: 4
                    color: "#101216"
                    border.color: "#303440"
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 8

                        Text {
                            Layout.fillWidth: true
                            text: backend ? backend.suggestedInstallCommand : ""
                            font.family: "monospace"
                            font.pixelSize: 12
                            color: "#58A6FF"
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: 12

                    Button {
                        text: qsTr("Close")
                        flat: true
                        onClicked: handleUiClose()
                    }

                    Button {
                        text: (backend && backend.installFailed) ? qsTr("Retry Install") : qsTr("Install Cloudflare WARP")
                        highlighted: true
                        onClicked: if (backend) backend.installWarp()
                    }
                }
            }
        }
    }

    // Modal Dialog 2: Service Not Running Prompt
    Rectangle {
        id: serviceDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.75)
        visible: false

        Rectangle {
            width: 480
            height: 240
            anchors.centerIn: parent
            radius: Math.max(8, (theme ? theme.radius : 0))
            color: "#1F212A"
            border.color: "#FF9F0A"
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 16

                Text {
                    text: "⚙️ " + qsTr("WARP Service Not Running")
                    font.pixelSize: 18
                    font.bold: true
                    color: "#FFFFFF"
                }

                Text {
                    Layout.fillWidth: true
                    text: qsTr("The Cloudflare WARP background service (warp-svc) is currently stopped. Would you like to start it now to enable VPN and status monitoring?")
                    font.pixelSize: 13
                    color: "#C5CCD6"
                    wrapMode: Text.WordWrap
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: 12

                    Button {
                        text: qsTr("Later")
                        flat: true
                        onClicked: serviceDialog.visible = false
                    }

                    Button {
                        text: qsTr("Start Service")
                        highlighted: true
                        onClicked: {
                            serviceDialog.visible = false
                            if (backend) backend.startService()
                        }
                    }
                }
            }
        }
    }

    // Modal Dialog 3: Missing Registration Prompt
    Rectangle {
        id: registrationDialog
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.75)
        visible: false

        Rectangle {
            width: 480
            height: 250
            anchors.centerIn: parent
            radius: Math.max(8, (theme ? theme.radius : 0))
            color: "#1F212A"
            border.color: (theme && theme.accent) ? theme.accent : "#FFD60A"
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 16

                Text {
                    text: "📝 " + qsTr("WARP Registration Required")
                    font.pixelSize: 18
                    font.bold: true
                    color: "#FFFFFF"
                }

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Missing client registration detected (warp-cli registration show). Would you like to create a new registration now? (Terms of Service will be accepted automatically).")
                    font.pixelSize: 13
                    color: "#C5CCD6"
                    wrapMode: Text.WordWrap
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: 12

                    Button {
                        text: qsTr("Later")
                        flat: true
                        onClicked: registrationDialog.visible = false
                    }

                    Button {
                        text: qsTr("Create Registration (Y)")
                        highlighted: true
                        onClicked: {
                            registrationDialog.visible = false
                            if (backend) backend.registerWarp()
                        }
                    }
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
            width: 460
            height: 400
            anchors.centerIn: parent
            radius: Math.max(8, (theme ? theme.radius : 0))
            color: "#1E2028"
            border.color: (theme && theme.accent) ? theme.accent : "#FFD60A"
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
                    Label { text: "<b>[ Q ]</b> : " + (backend && backend.minimizeToTray ? qsTr("Close Window (Keep in tray)") : qsTr("Quit (Disable All Services)")); font.pixelSize: 13 }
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
