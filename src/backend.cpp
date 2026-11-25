#include "backend.h"

#include <QStandardPaths>
#include <QRegularExpression>
#include <QCoreApplication>
#include <QFile>
#include <QDebug>
#include <unistd.h>

Backend::Backend(QObject *parent)
    : QObject(parent),
      m_availableModes{"warp", "doh", "warp+doh", "dot", "warp+dot", "proxy", "tunnel_only"} {

    m_isElevated = checkElevation();
    if (m_isElevated) {
        startSudoHold();
    }

    QSettings settings("omarchy", "warpman");
    m_minimizeToTray = settings.value("minimizeToTray", true).toBool();

    connect(&m_pollTimer, &QTimer::timeout, this, &Backend::refreshStatus);
    m_pollTimer.setInterval(3000);
    m_pollTimer.start();

    connect(&m_sudoKeepAliveTimer, &QTimer::timeout, this, &Backend::refreshSudoKeepAlive);
    m_sudoKeepAliveTimer.setInterval(45000); // Keep sudo alive every 45s

    refreshStatus();
}

Backend::~Backend() {
    stopSudoHold();
}

void Backend::startSudoHold() {
    if (!m_sudoKeepAliveTimer.isActive()) {
        m_sudoKeepAliveTimer.start();
    }
}

void Backend::stopSudoHold() {
    m_sudoKeepAliveTimer.stop();
    m_sessionPassword.fill('\0');
    m_sessionPassword.clear();
    if (m_isElevated && geteuid() != 0) {
        // Invalidate sudo credentials on application exit
        QProcess::execute("sudo", {"-k"});
    }
}

void Backend::refreshSudoKeepAlive() {
    if (m_isElevated && geteuid() != 0) {
        if (!m_sessionPassword.isEmpty()) {
            QProcess proc;
            proc.start("sudo", {"-S", "-p", "", "-v"});
            proc.write((m_sessionPassword + "\n").toUtf8());
            proc.closeWriteChannel();
            if (proc.waitForFinished(3000) && proc.exitCode() == 0) {
                return;
            }
        }

        QProcess proc;
        proc.start("sudo", {"-n", "-v"});
        proc.waitForFinished(2000);
        if (proc.exitCode() != 0 && m_sessionPassword.isEmpty()) {
            m_isElevated = false;
            m_sudoKeepAliveTimer.stop();
            emit elevationChanged();
        }
    }
}

bool Backend::checkElevation() {
    if (geteuid() == 0) {
        return true;
    }
    if (!m_sessionPassword.isEmpty()) {
        return true;
    }
    if (QFile::exists("/etc/polkit-1/rules.d/10-warpman.rules") ||
        QFile::exists("/usr/share/polkit-1/rules.d/10-warpman.rules")) {
        return true;
    }
    QProcess proc;
    proc.start("sudo", {"-n", "true"});
    proc.waitForFinished(800);
    return (proc.exitCode() == 0);
}

bool Backend::runPrivileged(const QString &command, const QStringList &args) {
    if (geteuid() == 0) {
        QProcess proc;
        proc.start(command, args);
        return proc.waitForFinished(15000) && (proc.exitCode() == 0);
    }

    // Try passwordless sudo first
    {
        QProcess proc;
        QStringList fullArgs = QStringList{"-n", command} + args;
        proc.start("sudo", fullArgs);
        if (proc.waitForFinished(4000) && proc.exitCode() == 0) {
            return true;
        }
    }

    // Try sudo with held session password
    if (!m_sessionPassword.isEmpty()) {
        QProcess proc;
        QStringList fullArgs = QStringList{"-S", "-p", "", command} + args;
        proc.start("sudo", fullArgs);
        proc.write((m_sessionPassword + "\n").toUtf8());
        proc.closeWriteChannel();
        if (proc.waitForFinished(15000) && proc.exitCode() == 0) {
            return true;
        }
    }

    // Fallback to direct execution (e.g. systemctl when polkit rule is active)
    {
        QProcess proc;
        proc.start(command, args);
        if (proc.waitForFinished(10000) && proc.exitCode() == 0) {
            return true;
        }
    }

    return false;
}

void Backend::ensurePolkitRule() {
    if (QFile::exists("/etc/polkit-1/rules.d/10-warpman.rules") ||
        QFile::exists("/usr/share/polkit-1/rules.d/10-warpman.rules")) {
        return;
    }

    const QString ruleContent =
        "// Allow members of wheel, sudo or admin to manage warp-svc.service without password prompts\n"
        "polkit.addRule(function(action, subject) {\n"
        "    if ((action.id == \"org.freedesktop.systemd1.manage-units\" ||\n"
        "         action.id == \"org.freedesktop.systemd1.manage-unit-files\") &&\n"
        "        (action.lookup(\"unit\") == \"warp-svc.service\" ||\n"
        "         action.lookup(\"unit\") == \"warp-svc\" ||\n"
        "         (action.lookup(\"files\") && action.lookup(\"files\").indexOf(\"warp-svc\") >= 0)) &&\n"
        "        (subject.isInGroup(\"wheel\") || subject.isInGroup(\"sudo\") || subject.isInGroup(\"admin\"))) {\n"
        "        return polkit.Result.YES;\n"
        "    }\n"
        "});\n";

    QString script = QString("mkdir -p /etc/polkit-1/rules.d && "
                             "cat << 'EOF' > /etc/polkit-1/rules.d/10-warpman.rules\n%1EOF\n"
                             "chmod 644 /etc/polkit-1/rules.d/10-warpman.rules")
                         .arg(ruleContent);

    runPrivileged("bash", {"-c", script});
}

bool Backend::authenticateSudo(const QString &password) {
    setBusy(true);
    m_sudoAuthFailed = false;
    emit sudoAuthFailedChanged();

    QProcess proc;
    proc.start("sudo", {"-S", "-p", "", "-v"});
    proc.write((password + "\n").toUtf8());
    proc.closeWriteChannel();

    if (proc.waitForFinished(8000) && proc.exitCode() == 0) {
        m_sessionPassword = password;
        m_isElevated = true;
        m_sudoAuthFailed = false;
        m_sudoGateActive = false;

        // Auto-install Polkit rule to eliminate any further prompts from systemd/polkit
        ensurePolkitRule();

        startSudoHold();

        emit elevationChanged();
        emit sudoAuthFailedChanged();
        emit sudoGateActiveChanged();

        setMessage("Privileges granted. Session authorized without further password prompts.");
        sendNotification("Cloudflare WARP Manager", "Administrative privileges active for session.", "low", "security-high");
        setBusy(false);

        // Resume startup verification
        const QString warpCli = QStandardPaths::findExecutable("warp-cli");
        m_isInstalled = !warpCli.isEmpty();
        if (!m_isInstalled) {
            emit installPromptRequested();
        } else if (!m_isServiceActive) {
            emit servicePromptRequested();
        } else {
            checkRegistration();
        }

        return true;
    } else {
        m_isElevated = false;
        m_sudoAuthFailed = true;
        emit elevationChanged();
        emit sudoAuthFailedChanged();
        setMessage("Authentication failed. Incorrect password.");
        setBusy(false);
        return false;
    }
}

void Backend::dismissSudoGate() {
    m_sudoGateActive = false;
    m_sudoAuthFailed = false;
    emit sudoGateActiveChanged();
    emit sudoAuthFailedChanged();
    setMessage("Running in unprivileged mode.");

    // Resume remaining checks
    const QString warpCli = QStandardPaths::findExecutable("warp-cli");
    m_isInstalled = !warpCli.isEmpty();
    if (!m_isInstalled) {
        emit installPromptRequested();
    } else if (!m_isServiceActive) {
        emit servicePromptRequested();
    } else {
        checkRegistration();
    }
}

void Backend::setMinimizeToTray(bool value) {
    if (m_minimizeToTray != value) {
        m_minimizeToTray = value;
        QSettings settings("omarchy", "warpman");
        settings.setValue("minimizeToTray", m_minimizeToTray);
        emit minimizeToTrayChanged();
    }
}

void Backend::setBusy(bool busy) {
    if (m_isBusy != busy) {
        m_isBusy = busy;
        emit busyChanged();
    }
}

void Backend::setMessage(const QString &msg) {
    m_lastMessage = msg;
    emit messageChanged();
}

QString Backend::executeCommand(const QString &program, const QStringList &args) {
    QProcess proc;
    proc.start(program, args);
    proc.waitForFinished(10000);
    return QString::fromUtf8(proc.readAllStandardOutput() + proc.readAllStandardError()).trimmed();
}

void Backend::sendNotification(const QString &title, const QString &message,
                               const QString &urgency, const QString &icon) {
    emit notificationRequested(title, message);

    QString iconName = icon.isEmpty() ? "network-vpn" : icon;
    QString urgencyLevel = urgency.isEmpty() ? "normal" : urgency;

    // Optimized notify-send with in-place updates, categories, and auto-expiration
    QStringList args{
        "-a", "Warpman",
        "-i", iconName,
        "-u", urgencyLevel,
        "-t", "3500",
        "-h", "string:x-canonical-private-synchronous:warpman",
        "-h", "string:category:network.vpn",
        title,
        message
    };
    QProcess::startDetached("notify-send", args);
}

QString Backend::suggestedInstallCommand() const {
    if (QFile::exists("/etc/arch-release")) {
        if (!QStandardPaths::findExecutable("yay").isEmpty()) {
            return "yay -S cloudflare-warp-bin";
        }
        return "sudo pacman -S cloudflare-warp-bin";
    } else if (QFile::exists("/etc/fedora-release")) {
        return "sudo dnf install cloudflare-warp";
    } else if (QFile::exists("/etc/debian_version")) {
        return "sudo apt-get install cloudflare-warp";
    }
    return "yay -S cloudflare-warp-bin";
}

void Backend::installWarp() {
    setBusy(true);
    setMessage("Installing Cloudflare WARP client...");
    m_installFailed = false;

    if (QFile::exists("/etc/arch-release")) {
        if (!QStandardPaths::findExecutable("yay").isEmpty()) {
            QProcess::execute("yay", {"-S", "--noconfirm", "--needed", "cloudflare-warp-bin"});
        } else if (!QStandardPaths::findExecutable("paru").isEmpty()) {
            QProcess::execute("paru", {"-S", "--noconfirm", "--needed", "cloudflare-warp-bin"});
        } else {
            runPrivileged("pacman", {"-S", "--noconfirm", "--needed", "cloudflare-warp-bin"});
        }
    } else if (QFile::exists("/etc/fedora-release")) {
        runPrivileged("dnf", {"install", "-y", "cloudflare-warp"});
    } else {
        runPrivileged("apt-get", {"install", "-y", "cloudflare-warp"});
    }

    refreshStatus();
    if (m_isInstalled) {
        m_installFailed = false;
        setMessage("Cloudflare WARP installed successfully.");
        sendNotification("Cloudflare WARP", "Installation successful. Starting service...", "normal", "software-installed");
        startService();
    } else {
        m_installFailed = true;
        setMessage("Installation failed. Please run manual install command.");
        sendNotification("Warpman", "Installation failed. Manual installation required.", "critical", "dialog-error");
    }

    setBusy(false);
    emit installStatusChanged();
}

void Backend::updateModeDescription() {
    QString m = m_currentMode.toLower();
    if (m == "warp") {
        m_modeDescription = "WARP: Encrypts DNS and routes all network traffic through Cloudflare.";
    } else if (m == "doh") {
        m_modeDescription = "DoH: Encrypts DNS queries over HTTPS (1.1.1.1) without tunneling traffic.";
    } else if (m == "warp+doh") {
        m_modeDescription = "WARP + DoH: Full VPN tunnel with DNS-over-HTTPS resolution.";
    } else if (m == "dot") {
        m_modeDescription = "DoT: Encrypts DNS queries over TLS without tunneling traffic.";
    } else if (m == "warp+dot") {
        m_modeDescription = "WARP + DoT: Full VPN tunnel with DNS-over-TLS resolution.";
    } else if (m == "proxy") {
        m_modeDescription = "Proxy: Runs a local SOCKS5 proxy port without modifying system routing.";
    } else if (m == "tunnel_only") {
        m_modeDescription = "Tunnel Only: Tunnels traffic while keeping existing DNS servers.";
    } else {
        m_modeDescription = "Current operation mode: " + m_currentMode;
    }
}

void Backend::checkStartupState() {
    // 1. Sudo gate on app opening: check if privileges are held
    m_isElevated = checkElevation();
    emit elevationChanged();

    if (!m_isElevated) {
        m_sudoGateActive = true;
        emit sudoGateActiveChanged();
        emit sudoGateRequested();
        return; // Gate opens upfront; user enters password once to unlock session hold
    }

    // 2. Pre-service installation check
    const QString warpCli = QStandardPaths::findExecutable("warp-cli");
    m_isInstalled = !warpCli.isEmpty();
    if (!m_isInstalled) {
        emit installPromptRequested();
        return;
    }

    // 3. Service status check
    if (!m_isServiceActive) {
        emit servicePromptRequested();
        return;
    }

    // 4. Registration check
    checkRegistration();
}

void Backend::checkRegistration() {
    if (!m_isInstalled || !m_isServiceActive) {
        return;
    }

    QString regOutput = executeCommand("warp-cli", {"registration", "show"});
    if (regOutput.contains("Missing registration", Qt::CaseInsensitive) ||
        regOutput.contains("Error: Missing", Qt::CaseInsensitive) ||
        regOutput.contains("No registration", Qt::CaseInsensitive)) {
        m_isRegistered = false;
        emit registrationChanged();
        emit registrationPromptRequested();
    } else {
        m_isRegistered = true;
        emit registrationChanged();
    }
}

void Backend::refreshStatus() {
    const QString warpCli = QStandardPaths::findExecutable("warp-cli");
    m_isInstalled = !warpCli.isEmpty();

    if (!m_isInstalled) {
        m_isServiceActive = false;
        m_isRegistered = false;
        m_isConnected = false;
        m_statusText = "Cloudflare WARP (warp-cli) is not installed";
        m_currentMode = "none";
        updateModeDescription();
        emit statusChanged();
        return;
    }

    // Check systemd service status
    QProcess svcProc;
    svcProc.start("systemctl", {"is-active", "--quiet", "warp-svc"});
    svcProc.waitForFinished(1500);
    bool previousActive = m_isServiceActive;
    m_isServiceActive = (svcProc.exitCode() == 0);

    if (!m_isServiceActive) {
        m_isConnected = false;
        m_statusText = "Background service (warp-svc) is stopped";
        emit statusChanged();
        return;
    }

    // Check registration if service just became active
    if (!previousActive && m_isServiceActive) {
        checkRegistration();
    }

    // Get warp-cli status
    QString statusOutput = executeCommand("warp-cli", {"status"});
    bool newlyConnected = false;
    if (statusOutput.contains("Connected", Qt::CaseInsensitive) && 
        !statusOutput.contains("Disconnected", Qt::CaseInsensitive) &&
        !statusOutput.contains("Connecting", Qt::CaseInsensitive)) {
        newlyConnected = true;
        m_statusText = "Connected to Cloudflare WARP";
    } else if (statusOutput.contains("Connecting", Qt::CaseInsensitive)) {
        newlyConnected = false;
        m_statusText = "Connecting...";
    } else {
        newlyConnected = false;
        m_statusText = "Disconnected";
    }

    // Detect actual state transition for clean notifications
    if (m_initialStatusChecked && m_isConnected != newlyConnected) {
        if (newlyConnected) {
            sendNotification("Cloudflare WARP", "Connected: Traffic is encrypted and tunneled.", "normal", "network-vpn");
        } else {
            sendNotification("Cloudflare WARP", "Disconnected: Normal network routing restored.", "low", "network-offline");
        }
    }
    m_isConnected = newlyConnected;
    m_initialStatusChecked = true;

    // Determine current mode
    QString modeOutput = executeCommand("warp-cli", {"mode"});
    QRegularExpression modeRe(R"re((?:Current mode|Mode):\s*([a-zA-Z0-9_+]+))re", QRegularExpression::CaseInsensitiveOption);
    auto match = modeRe.match(modeOutput);
    if (match.hasMatch()) {
        m_currentMode = match.captured(1).trimmed().toLower();
    } else {
        QString settingsOutput = executeCommand("warp-cli", {"settings"});
        auto setMatch = modeRe.match(settingsOutput);
        if (setMatch.hasMatch()) {
            m_currentMode = setMatch.captured(1).trimmed().toLower();
        }
    }

    updateModeDescription();
    emit statusChanged();
}

void Backend::startService() {
    setBusy(true);
    setMessage("Starting warp-svc daemon...");
    
    runPrivileged("systemctl", {"start", "warp-svc"});

    refreshStatus();
    if (m_isServiceActive) {
        setMessage("WARP service started successfully.");
        sendNotification("Cloudflare WARP", "Background service (warp-svc) is active.", "low", "dialog-information");
        checkRegistration();
    } else {
        setMessage("Could not start WARP service (elevated permission required).");
        sendNotification("Cloudflare WARP", "Failed to start warp-svc.", "critical", "dialog-error");
    }
    setBusy(false);
}

void Backend::stopService() {
    setBusy(true);
    setMessage("Stopping warp-svc daemon...");
    
    if (m_isConnected) {
        executeCommand("warp-cli", {"disconnect"});
    }

    runPrivileged("systemctl", {"stop", "warp-svc"});

    refreshStatus();
    setMessage("WARP service stopped.");
    sendNotification("Cloudflare WARP", "Background service stopped.", "low", "dialog-information");
    setBusy(false);
}

void Backend::connectWarp() {
    if (!m_isInstalled) {
        setMessage("Error: warp-cli is not installed");
        return;
    }

    setBusy(true);
    setMessage("Connecting to Cloudflare WARP...");

    if (!m_isServiceActive) {
        startService();
    }

    executeCommand("warp-cli", {"connect"});
    refreshStatus();

    if (m_isConnected) {
        sendNotification("Cloudflare WARP", "Connected: Traffic is encrypted and tunneled.", "normal", "network-vpn");
        setMessage("Connected to Cloudflare WARP.");
    } else {
        setMessage("Connection command sent.");
    }
    setBusy(false);
}

void Backend::disconnectWarp() {
    if (!m_isInstalled) return;

    setBusy(true);
    setMessage("Disconnecting...");

    executeCommand("warp-cli", {"disconnect"});
    refreshStatus();

    sendNotification("Cloudflare WARP", "Disconnected: Normal network routing restored.", "low", "network-offline");
    setMessage("WARP Disconnected.");
    setBusy(false);
}

void Backend::toggleWarp() {
    if (m_isConnected) {
        disconnectWarp();
    } else {
        connectWarp();
    }
}

void Backend::setMode(const QString &mode) {
    if (!m_isInstalled || mode.isEmpty()) return;

    setBusy(true);
    setMessage(QString("Setting mode to %1...").arg(mode));

    QString out = executeCommand("warp-cli", {"mode", mode});
    if (out.contains("error", Qt::CaseInsensitive)) {
        executeCommand("warp-cli", {"set-mode", mode});
    }

    refreshStatus();
    setMessage(QString("Mode updated to: %1").arg(m_currentMode));
    sendNotification("Cloudflare WARP", QString("Mode switched to: %1").arg(m_currentMode.toUpper()), "low", "network-vpn");
    setBusy(false);
}

void Backend::registerWarp() {
    if (!m_isInstalled) return;

    setBusy(true);
    setMessage("Registering WARP client (accepting Terms)...");

    if (!m_isServiceActive) {
        startService();
    }

    // Auto-confirm terms of service prompt with --accept-tos or piped confirmation
    QProcess proc;
    proc.start("bash", {"-c", "warp-cli --accept-tos registration new 2>&1 || printf 'y\\nyes\\n' | warp-cli registration new 2>&1 || yes | warp-cli registration new 2>&1"});
    proc.waitForFinished(15000);
    QString out = QString::fromUtf8(proc.readAllStandardOutput() + proc.readAllStandardError()).trimmed();

    checkRegistration();
    refreshStatus();

    if (m_isRegistered) {
        setMessage("Registration created successfully.");
        sendNotification("Cloudflare WARP", "Client registration created successfully.", "normal", "security-high");
    } else {
        setMessage("Registration response: " + out);
        sendNotification("Cloudflare WARP", "Registration failed: " + out, "critical", "dialog-error");
    }
    setBusy(false);
}

void Backend::shutdownAndQuit() {
    setBusy(true);
    setMessage("Disabling all services and quitting...");

    // Disconnect client if connected
    if (m_isInstalled && m_isConnected) {
        executeCommand("warp-cli", {"disconnect"});
    }

    // Stop and disable background service using held privileges
    if (m_isServiceActive) {
        runPrivileged("systemctl", {"disable", "--now", "warp-svc"});
    }

    // Stop user desktop service if any
    executeCommand("systemctl", {"--user", "stop", "warp-desktop-svc"});

    stopSudoHold();
    QCoreApplication::quit();
}
