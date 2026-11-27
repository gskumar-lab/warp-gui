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

    // 1. Try passwordless sudo first
    {
        QProcess proc;
        QStringList fullArgs = QStringList{"-n", command} + args;
        proc.start("sudo", fullArgs);
        if (proc.waitForFinished(4000) && proc.exitCode() == 0) {
            return true;
        }
    }

    // 2. Try sudo with held session password
    if (!m_sessionPassword.isEmpty()) {
        QProcess proc;
        QStringList fullArgs = QStringList{"-S", "-p", "", command} + args;
        proc.start("sudo", fullArgs);
        if (proc.waitForStarted(2000)) {
            proc.write((m_sessionPassword + "\n").toUtf8());
            proc.waitForBytesWritten(2000);
            proc.closeWriteChannel();
            if (proc.waitForFinished(15000) && proc.exitCode() == 0) {
                return true;
            }
        }
    }

    // 3. Direct execution (succeeds if polkit rule is active)
    {
        QProcess proc;
        proc.start(command, args);
        if (proc.waitForFinished(10000) && proc.exitCode() == 0) {
            return true;
        }
    }

    // 4. Fallback to pkexec
    {
        QProcess proc;
        proc.start("pkexec", QStringList{command} + args);
        if (proc.waitForFinished(15000) && proc.exitCode() == 0) {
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
        "// Allow members of wheel, sudo or admin to manage warp-svc and warp-taskbar services without password prompts\n"
        "polkit.addRule(function(action, subject) {\n"
        "    if ((action.id == \"org.freedesktop.systemd1.manage-units\" ||\n"
        "         action.id == \"org.freedesktop.systemd1.manage-unit-files\") &&\n"
        "        (action.lookup(\"unit\") == \"warp-svc.service\" ||\n"
        "         action.lookup(\"unit\") == \"warp-svc\" ||\n"
        "         action.lookup(\"unit\") == \"warp-taskbar.service\" ||\n"
        "         action.lookup(\"unit\") == \"warp-taskbar\" ||\n"
        "         (action.lookup(\"files\") && (action.lookup(\"files\").indexOf(\"warp-svc\") >= 0 || action.lookup(\"files\").indexOf(\"warp-taskbar\") >= 0))) &&\n"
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

bool Backend::requestPolkitAuthorization() {
    setBusy(true);
    setMessage("Requesting system authorization via Polkit...");
    m_sudoAuthFailed = false;
    m_lastAuthError = "";
    emit sudoAuthFailedChanged();

    const QString ruleContent =
        "// Allow members of wheel, sudo or admin to manage warp-svc and warp-taskbar services without password prompts\n"
        "polkit.addRule(function(action, subject) {\n"
        "    if ((action.id == \"org.freedesktop.systemd1.manage-units\" ||\n"
        "         action.id == \"org.freedesktop.systemd1.manage-unit-files\") &&\n"
        "        (action.lookup(\"unit\") == \"warp-svc.service\" ||\n"
        "         action.lookup(\"unit\") == \"warp-svc\" ||\n"
        "         action.lookup(\"unit\") == \"warp-taskbar.service\" ||\n"
        "         action.lookup(\"unit\") == \"warp-taskbar\" ||\n"
        "         (action.lookup(\"files\") && (action.lookup(\"files\").indexOf(\"warp-svc\") >= 0 || action.lookup(\"files\").indexOf(\"warp-taskbar\") >= 0))) &&\n"
        "        (subject.isInGroup(\"wheel\") || subject.isInGroup(\"sudo\") || subject.isInGroup(\"admin\"))) {\n"
        "        return polkit.Result.YES;\n"
        "    }\n"
        "});\n";

    QString script = QString("mkdir -p /etc/polkit-1/rules.d && "
                             "cat << 'EOF' > /etc/polkit-1/rules.d/10-warpman.rules\n%1EOF\n"
                             "chmod 644 /etc/polkit-1/rules.d/10-warpman.rules")
                         .arg(ruleContent);

    QProcess proc;
    proc.start("pkexec", {"bash", "-c", script});
    bool finished = proc.waitForFinished(60000);

    if (finished && proc.exitCode() == 0) {
        m_isElevated = true;
        m_sudoAuthFailed = false;
        m_sudoGateActive = false;
        m_lastAuthError = "";

        emit elevationChanged();
        emit sudoAuthFailedChanged();
        emit sudoGateActiveChanged();

        setMessage("Polkit rule installed. Service management authorized permanently.");
        sendNotification("Cloudflare WARP Manager", "Privileges authorized permanently via Polkit.", "normal", "security-high");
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
        QString err = QString::fromUtf8(proc.readAllStandardError()).trimmed();
        m_lastAuthError = err.isEmpty() ? "Polkit authorization cancelled or failed." : err;
        m_sudoAuthFailed = true;
        emit sudoAuthFailedChanged();
        setMessage("Polkit authorization failed: " + m_lastAuthError);
        setBusy(false);
        return false;
    }
}

bool Backend::authenticateSudo(const QString &password) {
    if (password.isEmpty()) {
        m_lastAuthError = "Password cannot be empty.";
        m_sudoAuthFailed = true;
        emit sudoAuthFailedChanged();
        return false;
    }

    setBusy(true);
    m_sudoAuthFailed = false;
    m_lastAuthError = "";
    emit sudoAuthFailedChanged();

    QProcess proc;
    proc.start("sudo", {"-S", "-p", "", "-v"});
    if (!proc.waitForStarted(2000)) {
        m_lastAuthError = "Failed to launch sudo: " + proc.errorString();
        m_sudoAuthFailed = true;
        emit sudoAuthFailedChanged();
        setBusy(false);
        return false;
    }

    proc.write((password + "\n").toUtf8());
    proc.waitForBytesWritten(2000);
    proc.closeWriteChannel();

    bool finished = proc.waitForFinished(10000);
    int exitCode = proc.exitCode();
    QString errOutput = QString::fromUtf8(proc.readAllStandardError()).trimmed();

    if (finished && exitCode == 0) {
        m_sessionPassword = password;
        m_isElevated = true;
        m_sudoAuthFailed = false;
        m_sudoGateActive = false;
        m_lastAuthError = "";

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
        if (!errOutput.isEmpty()) {
            m_lastAuthError = errOutput;
        } else {
            m_lastAuthError = "Incorrect password or sudo rejected input. Try System Prompt (Polkit).";
        }

        emit elevationChanged();
        emit sudoAuthFailedChanged();
        setMessage("Authentication failed: " + m_lastAuthError);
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

QString Backend::distroFamily() const {
    QFile file("/etc/os-release");
    if (!file.exists()) {
        file.setFileName("/usr/lib/os-release");
    }
    QString id;
    QString idLike;
    if (file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&file);
        while (!in.atEnd()) {
            QString line = in.readLine().trimmed();
            if (line.startsWith("ID=")) {
                id = line.mid(3).remove('"').remove('\'').toLower();
            } else if (line.startsWith("ID_LIKE=")) {
                idLike = line.mid(8).remove('"').remove('\'').toLower();
            }
        }
        file.close();
    }

    if (id == "arch" || idLike.contains("arch") || QFile::exists("/etc/arch-release")) {
        return "arch";
    }
    if (id == "fedora" || id == "rhel" || id == "centos" || id == "rocky" || id == "almalinux" ||
        idLike.contains("fedora") || idLike.contains("rhel") ||
        QFile::exists("/etc/fedora-release") || QFile::exists("/etc/redhat-release")) {
        return "fedora";
    }
    if (id == "debian" || id == "ubuntu" || id == "linuxmint" || id == "pop" || id == "elementary" ||
        id == "zorin" || id == "kali" || idLike.contains("debian") || idLike.contains("ubuntu") ||
        QFile::exists("/etc/debian_version")) {
        return "debian";
    }
    if (id.contains("suse") || idLike.contains("suse") || QFile::exists("/etc/SuSE-release")) {
        return "suse";
    }

    // Binary executables fallback
    if (!QStandardPaths::findExecutable("pacman").isEmpty()) {
        return "arch";
    }
    if (!QStandardPaths::findExecutable("dnf").isEmpty()) {
        return "fedora";
    }
    if (!QStandardPaths::findExecutable("apt-get").isEmpty()) {
        return "debian";
    }
    if (!QStandardPaths::findExecutable("zypper").isEmpty()) {
        return "suse";
    }

    return "arch";
}

QString Backend::suggestedInstallCommand() const {
    QString family = distroFamily();
    if (family == "arch") {
        if (!QStandardPaths::findExecutable("yay").isEmpty()) {
            return "yay -S cloudflare-warp-bin";
        }
        if (!QStandardPaths::findExecutable("paru").isEmpty()) {
            return "paru -S cloudflare-warp-bin";
        }
        return "sudo pacman -S cloudflare-warp-bin";
    } else if (family == "fedora") {
        return "sudo dnf install cloudflare-warp";
    } else if (family == "debian") {
        return "sudo apt-get install cloudflare-warp";
    } else if (family == "suse") {
        return "sudo zypper install cloudflare-warp";
    }
    return "yay -S cloudflare-warp-bin";
}

QString Backend::buttonText() const {
    if (m_connectionState == "connecting" || m_connectionState == "disconnecting" || m_isBusy) {
        return "Waiting";
    }
    if (m_isConnected) {
        return "Disconnect";
    }
    return "Connect";
}

void Backend::installWarp() {
    setBusy(true);
    setMessage("Installing Cloudflare WARP client...");
    m_installFailed = false;

    QString family = distroFamily();
    if (family == "arch") {
        if (!QStandardPaths::findExecutable("yay").isEmpty()) {
            QProcess::execute("yay", {"-S", "--noconfirm", "--needed", "cloudflare-warp-bin"});
        } else if (!QStandardPaths::findExecutable("paru").isEmpty()) {
            QProcess::execute("paru", {"-S", "--noconfirm", "--needed", "cloudflare-warp-bin"});
        } else {
            runPrivileged("pacman", {"-S", "--noconfirm", "--needed", "cloudflare-warp-bin"});
        }
    } else if (family == "fedora") {
        runPrivileged("dnf", {"install", "-y", "cloudflare-warp"});
    } else if (family == "debian") {
        runPrivileged("apt-get", {"install", "-y", "cloudflare-warp"});
    } else if (family == "suse") {
        runPrivileged("zypper", {"--non-interactive", "install", "cloudflare-warp"});
    } else {
        if (!QStandardPaths::findExecutable("dnf").isEmpty()) {
            runPrivileged("dnf", {"install", "-y", "cloudflare-warp"});
        } else if (!QStandardPaths::findExecutable("apt-get").isEmpty()) {
            runPrivileged("apt-get", {"install", "-y", "cloudflare-warp"});
        } else if (!QStandardPaths::findExecutable("zypper").isEmpty()) {
            runPrivileged("zypper", {"--non-interactive", "install", "cloudflare-warp"});
        } else {
            runPrivileged("pacman", {"-S", "--noconfirm", "--needed", "cloudflare-warp-bin"});
        }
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
    // 1. Pre-service installation check
    const QString warpCli = QStandardPaths::findExecutable("warp-cli");
    m_isInstalled = !warpCli.isEmpty();
    if (!m_isInstalled) {
        emit installPromptRequested();
        return;
    }

    // 2. Query initial status
    refreshStatus();

    // 3. Elevation check
    m_isElevated = checkElevation();
    emit elevationChanged();

    // 4. If service is active, check registration immediately
    if (m_isServiceActive) {
        checkRegistration();
        return;
    }

    // 5. If service is stopped: prompt for elevation or service start
    if (!m_isElevated) {
        m_sudoGateActive = true;
        emit sudoGateActiveChanged();
        emit sudoGateRequested();
    } else {
        emit servicePromptRequested();
    }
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
        m_isTaskbarActive = false;
        m_isTaskbarEnabled = false;
        m_isRegistered = false;
        m_isConnected = false;
        m_connectionState = "uninstalled";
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

    // Check warp-taskbar process or user service status
    QProcess taskbarProc;
    taskbarProc.start("pgrep", {"-x", "warp-taskbar"});
    taskbarProc.waitForFinished(1000);
    m_isTaskbarActive = (taskbarProc.exitCode() == 0);
    if (!m_isTaskbarActive) {
        QProcess taskbarSvcProc;
        taskbarSvcProc.start("systemctl", {"--user", "is-active", "--quiet", "warp-taskbar"});
        taskbarSvcProc.waitForFinished(1000);
        m_isTaskbarActive = (taskbarSvcProc.exitCode() == 0);
    }

    // Check if warp-taskbar is enabled to start automatically on login
    QProcess taskbarEnabledProc;
    taskbarEnabledProc.start("systemctl", {"--user", "is-enabled", "--quiet", "warp-taskbar"});
    taskbarEnabledProc.waitForFinished(1000);
    m_isTaskbarEnabled = (taskbarEnabledProc.exitCode() == 0);

    if (!m_isServiceActive) {
        m_isConnected = false;
        m_connectionState = "service_stopped";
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
        !statusOutput.contains("Connecting", Qt::CaseInsensitive) &&
        !statusOutput.contains("Disconnecting", Qt::CaseInsensitive)) {
        
        // If we recently requested disconnect, don't prematurely report connected
        if (m_connectionState == "disconnecting" && m_transitionTimer.isValid() && m_transitionTimer.elapsed() < 8000) {
            newlyConnected = false;
            m_statusText = "Disconnecting...";
            m_pollTimer.setInterval(300);
        } else {
            newlyConnected = true;
            m_connectionState = "connected";
            m_statusText = "Connected to Cloudflare WARP";
            m_transitionTimer.invalidate();
            m_pollTimer.setInterval(3000);
        }
    } else if (statusOutput.contains("Connecting", Qt::CaseInsensitive)) {
        newlyConnected = false;
        m_connectionState = "connecting";
        m_statusText = "Connecting to Cloudflare WARP...";
        m_pollTimer.setInterval(400);
    } else if (statusOutput.contains("Disconnecting", Qt::CaseInsensitive)) {
        newlyConnected = false;
        m_connectionState = "disconnecting";
        m_statusText = "Disconnecting...";
        m_pollTimer.setInterval(400);
    } else {
        newlyConnected = false;
        if (m_connectionState == "connecting") {
            // Give daemon up to 15s to complete handshake before declaring failure
            if (m_transitionTimer.isValid() && m_transitionTimer.elapsed() < 15000) {
                m_statusText = "Connecting to Cloudflare WARP...";
                m_pollTimer.setInterval(400);
            } else {
                m_connectionState = "disconnected";
                m_statusText = "Disconnected";
                if (m_transitionTimer.isValid()) {
                    setMessage("Connection attempt timed out.");
                }
                m_transitionTimer.invalidate();
                m_pollTimer.setInterval(3000);
            }
        } else if (m_connectionState == "disconnecting") {
            m_connectionState = "disconnected";
            m_statusText = "Disconnected";
            m_transitionTimer.invalidate();
            m_pollTimer.setInterval(3000);
        } else {
            m_connectionState = "disconnected";
            m_statusText = "Disconnected";
            m_pollTimer.setInterval(3000);
        }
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

void Backend::stopWarpTaskbar() {
    // 1. Tell systemd to stop the user unit
    executeCommand("systemctl", {"--user", "stop", "warp-taskbar"});

    // 2. Mask in user scope so systemd will never auto-restart or boot-start it,
    // which overrides any global enablement in /etc/systemd/user
    executeCommand("systemctl", {"--user", "mask", "--now", "warp-taskbar"});
    executeCommand("systemctl", {"--user", "disable", "--now", "warp-taskbar"});

    // 3. Attempt global disable only if non-interactive sudo is available (never prompt via pkexec)
    QProcess globalProc;
    globalProc.start("sudo", {"-n", "systemctl", "--global", "disable", "--now", "warp-taskbar"});
    globalProc.waitForFinished(1000);

    // 4. Terminate lingering taskbar processes and crashpad telemetry handler
    executeCommand("pkill", {"-x", "warp-taskbar"});
    executeCommand("pkill", {"-f", "/usr/lib/warp/lib/crashpad_handler"});

    refreshStatus();
}

void Backend::enableWarpTaskbar() {
    executeCommand("systemctl", {"--user", "unmask", "warp-taskbar"});
    executeCommand("systemctl", {"--user", "enable", "--now", "warp-taskbar"});
    refreshStatus();
}

void Backend::stopService() {
    setBusy(true);
    setMessage("Stopping WARP services and processes...");
    
    if (m_isConnected) {
        executeCommand("warp-cli", {"disconnect"});
    }

    // Stop user desktop taskbar service and kill lingering processes
    stopWarpTaskbar();

    if (m_isServiceActive) {
        runPrivileged("systemctl", {"stop", "warp-svc"});
    }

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

    if (m_isConnected || m_connectionState == "connecting") {
        return;
    }

    setBusy(true);
    m_connectionState = "connecting";
    m_transitionTimer.restart();
    m_statusText = "Connecting to Cloudflare WARP...";
    setMessage("Connecting to Cloudflare WARP...");
    m_pollTimer.setInterval(300);
    emit statusChanged();

    if (!m_isServiceActive) {
        startService();
    }

    QProcess *proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, proc](int exitCode, QProcess::ExitStatus) {
        QString err = QString::fromUtf8(proc->readAllStandardError()).trimmed();
        proc->deleteLater();
        setBusy(false);
        if (exitCode != 0 && !err.isEmpty()) {
            setMessage("Connect error: " + err);
            sendNotification("Cloudflare WARP", "Failed to connect: " + err, "critical", "dialog-error");
            m_connectionState = "disconnected";
            m_transitionTimer.invalidate();
            m_pollTimer.setInterval(3000);
        } else {
            m_pollTimer.setInterval(300);
        }
        refreshStatus();
    });
    proc->start("warp-cli", {"connect"});
}

void Backend::disconnectWarp() {
    if (!m_isInstalled) return;

    if (!m_isConnected && m_connectionState != "connecting") {
        return;
    }

    setBusy(true);
    m_connectionState = "disconnecting";
    m_transitionTimer.restart();
    m_statusText = "Disconnecting...";
    setMessage("Disconnecting...");
    m_pollTimer.setInterval(300);
    emit statusChanged();

    QProcess *proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, proc](int exitCode, QProcess::ExitStatus) {
        QString err = QString::fromUtf8(proc->readAllStandardError()).trimmed();
        proc->deleteLater();
        setBusy(false);
        if (exitCode != 0 && !err.isEmpty()) {
            setMessage("Disconnect error: " + err);
            m_connectionState = "connected";
            m_transitionTimer.invalidate();
            m_pollTimer.setInterval(3000);
        } else {
            m_pollTimer.setInterval(300);
        }
        refreshStatus();
    });
    proc->start("warp-cli", {"disconnect"});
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

    // Stop, mask, and disable user desktop taskbar service and kill lingering processes
    stopWarpTaskbar();

    stopSudoHold();
    QCoreApplication::quit();
}
