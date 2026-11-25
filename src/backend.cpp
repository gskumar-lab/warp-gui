#include "backend.h"

#include <QStandardPaths>
#include <QRegularExpression>
#include <QDebug>

Backend::Backend(QObject *parent)
    : QObject(parent),
      m_availableModes{"warp", "doh", "warp+doh", "dot", "warp+dot", "proxy", "tunnel_only"} {
    
    connect(&m_pollTimer, &QTimer::timeout, this, &Backend::refreshStatus);
    m_pollTimer.setInterval(3000);
    m_pollTimer.start();

    refreshStatus();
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

void Backend::refreshStatus() {
    const QString warpCli = QStandardPaths::findExecutable("warp-cli");
    m_isInstalled = !warpCli.isEmpty();

    if (!m_isInstalled) {
        m_isServiceActive = false;
        m_isConnected = false;
        m_statusText = "WARP CLI is not installed";
        m_currentMode = "None";
        emit statusChanged();
        return;
    }

    // Check systemd service status
    QProcess svcProc;
    svcProc.start("systemctl", {"is-active", "--quiet", "warp-svc"});
    svcProc.waitForFinished(2000);
    m_isServiceActive = (svcProc.exitCode() == 0);

    if (!m_isServiceActive) {
        m_isConnected = false;
        m_statusText = "Service (warp-svc) is stopped";
        emit statusChanged();
        return;
    }

    // Get warp-cli status
    QString statusOutput = executeCommand("warp-cli", {"status"});
    if (statusOutput.contains("Connected", Qt::CaseInsensitive) && 
        !statusOutput.contains("Disconnected", Qt::CaseInsensitive)) {
        m_isConnected = true;
        m_statusText = "Connected to Cloudflare WARP";
    } else if (statusOutput.contains("Connecting", Qt::CaseInsensitive)) {
        m_isConnected = false;
        m_statusText = "Connecting...";
    } else {
        m_isConnected = false;
        m_statusText = "Disconnected";
    }

    // Determine current mode from warp-cli settings
    QString settingsOutput = executeCommand("warp-cli", {"settings"});
    QRegularExpression modeRe(R"re(Mode:\s*([^\n\r]+))re", QRegularExpression::CaseInsensitiveOption);
    auto match = modeRe.match(settingsOutput);
    if (match.hasMatch()) {
        m_currentMode = match.captured(1).trimmed();
    } else {
        // Fallback to checking mode command
        QString modeOutput = executeCommand("warp-cli", {"mode"});
        if (!modeOutput.isEmpty()) {
            m_currentMode = modeOutput.section(':', -1).trimmed();
        }
    }

    emit statusChanged();
}

void Backend::startService() {
    setBusy(true);
    setMessage("Starting warp-svc daemon...");
    
    QProcess::execute("pkexec", {"systemctl", "start", "warp-svc"});
    refreshStatus();
    setBusy(false);
}

void Backend::stopService() {
    setBusy(true);
    setMessage("Stopping warp-svc daemon...");
    
    if (m_isConnected) {
        executeCommand("warp-cli", {"disconnect"});
    }
    QProcess::execute("pkexec", {"systemctl", "stop", "warp-svc"});
    refreshStatus();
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
        setMessage("Connection in progress or verification pending.");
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

    // Try modern 'warp-cli mode <mode>' first, fallback to 'warp-cli set-mode'
    QString out = executeCommand("warp-cli", {"mode", mode});
    if (out.contains("error", Qt::CaseInsensitive)) {
        executeCommand("warp-cli", {"set-mode", mode});
    }

    refreshStatus();
    setMessage(QString("Mode set to: %1").arg(mode));
    setBusy(false);
}

void Backend::registerWarp() {
    if (!m_isInstalled) return;

    setBusy(true);
    setMessage("Registering WARP client...");

    if (!m_isServiceActive) {
        startService();
    }

    // Try registration new or register
    executeCommand("warp-cli", {"registration", "delete"});
    executeCommand("warp-cli", {"registration", "new"});

    refreshStatus();
    setMessage("Registration completed.");
    setBusy(false);
}
