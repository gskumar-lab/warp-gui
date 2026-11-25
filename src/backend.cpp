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

    QSettings settings("omarchy", "warpman");
    m_minimizeToTray = settings.value("minimizeToTray", true).toBool();

    connect(&m_pollTimer, &QTimer::timeout, this, &Backend::refreshStatus);
    m_pollTimer.setInterval(3000);
    m_pollTimer.start();

    refreshStatus();
}

void Backend::setMinimizeToTray(bool value) {
    if (m_minimizeToTray != value) {
        m_minimizeToTray = value;
        QSettings settings("omarchy", "warpman");
        settings.setValue("minimizeToTray", m_minimizeToTray);
        emit minimizeToTrayChanged();
    }
}

bool Backend::checkElevation() {
    if (geteuid() == 0) {
        return true;
    }
    QProcess proc;
    proc.start("sudo", {"-n", "true"});
    proc.waitForFinished(800);
    return (proc.exitCode() == 0);
}

void Backend::requestElevation() {
    setBusy(true);
    setMessage("Requesting elevated permissions...");

    QProcess proc;
    if (!QStandardPaths::findExecutable("pkexec").isEmpty()) {
        proc.start("pkexec", {"true"});
    } else {
        proc.start("sudo", {"-v"});
    }

    if (proc.waitForFinished(60000) && proc.exitCode() == 0) {
        m_isElevated = true;
        setMessage("Elevated permissions granted.");
        emit elevationChanged();
    } else {
        m_isElevated = checkElevation();
        if (m_isElevated) {
            setMessage("Elevated permissions available.");
            emit elevationChanged();
        } else {
            setMessage("Elevated permissions not granted.");
        }
    }
    setBusy(false);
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

void Backend::sendNotification(const QString &title, const QString &message) {
    emit notificationRequested(title, message);
    QProcess::startDetached("notify-send", {"-i", "network-vpn", "-a", "Warpman", title, message});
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
            QProcess::execute("pkexec", {"pacman", "-S", "--noconfirm", "--needed", "cloudflare-warp-bin"});
        }
    } else if (QFile::exists("/etc/fedora-release")) {
        QProcess::execute("pkexec", {"dnf", "install", "-y", "cloudflare-warp"});
    } else {
        QProcess::execute("pkexec", {"apt-get", "install", "-y", "cloudflare-warp"});
    }

    refreshStatus();
    if (m_isInstalled) {
        m_installFailed = false;
        setMessage("Cloudflare WARP installed successfully.");
        sendNotification("Cloudflare WARP", "Installation successful. Starting service...");
        startService();
    } else {
        m_installFailed = true;
        setMessage("Installation failed. Please run manual install command.");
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
    // Silently check if already elevated without prompting
    m_isElevated = checkElevation();
    emit elevationChanged();

    // Requirement 1: Check if Cloudflare WARP is installed BEFORE service checkup
    const QString warpCli = QStandardPaths::findExecutable("warp-cli");
    m_isInstalled = !warpCli.isEmpty();
    if (!m_isInstalled) {
        emit installPromptRequested();
        return; // Halt startup checks until installed
    }

    // Requirement 2: Check service status
    if (!m_isServiceActive) {
        emit servicePromptRequested();
        return;
    }

    // 3. Check registration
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
    if (statusOutput.contains("Connected", Qt::CaseInsensitive) && 
        !statusOutput.contains("Disconnected", Qt::CaseInsensitive) &&
        !statusOutput.contains("Connecting", Qt::CaseInsensitive)) {
        m_isConnected = true;
        m_statusText = "Connected to Cloudflare WARP";
    } else if (statusOutput.contains("Connecting", Qt::CaseInsensitive)) {
        m_isConnected = false;
        m_statusText = "Connecting...";
    } else {
        m_isConnected = false;
        m_statusText = "Disconnected";
    }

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
    
    // Direct systemctl execution uses Polkit (org.freedesktop.systemd1.manage-units)
    // with auth_admin_keep session authorization or the warpman polkit rule
    int ret = QProcess::execute("systemctl", {"start", "warp-svc"});
    if (ret != 0) {
        if (!QStandardPaths::findExecutable("pkexec").isEmpty()) {
            QProcess::execute("pkexec", {"systemctl", "start", "warp-svc"});
        } else {
            QProcess::execute("sudo", {"systemctl", "start", "warp-svc"});
        }
    }

    refreshStatus();
    if (m_isServiceActive) {
        m_isElevated = true;
        emit elevationChanged();
        setMessage("WARP service started successfully.");
        checkRegistration();
    } else {
        setMessage("Could not start WARP service (elevated permission required).");
    }
    setBusy(false);
}

void Backend::stopService() {
    setBusy(true);
    setMessage("Stopping warp-svc daemon...");
    
    if (m_isConnected) {
        executeCommand("warp-cli", {"disconnect"});
    }

    int ret = QProcess::execute("systemctl", {"stop", "warp-svc"});
    if (ret != 0) {
        if (!QStandardPaths::findExecutable("pkexec").isEmpty()) {
            QProcess::execute("pkexec", {"systemctl", "stop", "warp-svc"});
        } else {
            QProcess::execute("sudo", {"systemctl", "stop", "warp-svc"});
        }
    }

    refreshStatus();
    setMessage("WARP service stopped.");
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
        sendNotification("Cloudflare WARP", "Connected successfully");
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

    sendNotification("Cloudflare WARP", "Disconnected");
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
    setBusy(false);
}

void Backend::registerWarp() {
    if (!m_isInstalled) return;

    setBusy(true);
    setMessage("Registering WARP client (accepting Terms)...");

    if (!m_isServiceActive) {
        startService();
    }

    // Auto-confirm terms of service prompt with "y\n" or "yes"
    QProcess proc;
    proc.start("bash", {"-c", "printf 'y\\nyes\\n' | warp-cli registration new 2>&1 || yes | warp-cli registration new 2>&1"});
    proc.waitForFinished(15000);
    QString out = QString::fromUtf8(proc.readAllStandardOutput() + proc.readAllStandardError()).trimmed();

    checkRegistration();
    refreshStatus();

    if (m_isRegistered) {
        setMessage("Registration created successfully.");
        sendNotification("Cloudflare WARP", "Client registration created successfully.");
    } else {
        setMessage("Registration response: " + out);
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

    // Stop and disable background service only if it was running
    if (m_isServiceActive) {
        int ret = QProcess::execute("systemctl", {"disable", "--now", "warp-svc"});
        if (ret != 0) {
            if (!QStandardPaths::findExecutable("pkexec").isEmpty()) {
                QProcess::execute("pkexec", {"systemctl", "disable", "--now", "warp-svc"});
            } else {
                QProcess::execute("sudo", {"systemctl", "disable", "--now", "warp-svc"});
            }
        }
    }

    // Stop user desktop service if any
    executeCommand("systemctl", {"--user", "stop", "warp-desktop-svc"});

    QCoreApplication::quit();
}
