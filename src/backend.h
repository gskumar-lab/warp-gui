#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QProcess>
#include <QSettings>
#include <QElapsedTimer>

class Backend : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool isInstalled READ isInstalled NOTIFY statusChanged)
    Q_PROPERTY(bool isElevated READ isElevated NOTIFY elevationChanged)
    Q_PROPERTY(bool isServiceActive READ isServiceActive NOTIFY statusChanged)
    Q_PROPERTY(bool isTaskbarActive READ isTaskbarActive NOTIFY statusChanged)
    Q_PROPERTY(bool isTaskbarEnabled READ isTaskbarEnabled NOTIFY statusChanged)
    Q_PROPERTY(bool isRegistered READ isRegistered NOTIFY registrationChanged)
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY statusChanged)
    Q_PROPERTY(QString connectionState READ connectionState NOTIFY statusChanged)
    Q_PROPERTY(bool isConnecting READ isConnecting NOTIFY statusChanged)
    Q_PROPERTY(bool isDisconnecting READ isDisconnecting NOTIFY statusChanged)
    Q_PROPERTY(bool isTransitioning READ isTransitioning NOTIFY statusChanged)
    Q_PROPERTY(QString buttonText READ buttonText NOTIFY statusChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)
    Q_PROPERTY(QString currentMode READ currentMode NOTIFY statusChanged)
    Q_PROPERTY(QString modeDescription READ modeDescription NOTIFY statusChanged)
    Q_PROPERTY(QStringList availableModes READ availableModes CONSTANT)
    Q_PROPERTY(bool isBusy READ isBusy NOTIFY busyChanged)
    Q_PROPERTY(QString lastMessage READ lastMessage NOTIFY messageChanged)
    Q_PROPERTY(bool installFailed READ installFailed NOTIFY installStatusChanged)
    Q_PROPERTY(QString suggestedInstallCommand READ suggestedInstallCommand CONSTANT)
    Q_PROPERTY(bool minimizeToTray READ minimizeToTray WRITE setMinimizeToTray NOTIFY minimizeToTrayChanged)
    Q_PROPERTY(bool hasShownTrayTip READ hasShownTrayTip WRITE setHasShownTrayTip NOTIFY hasShownTrayTipChanged)
    Q_PROPERTY(bool sudoAuthFailed READ sudoAuthFailed NOTIFY sudoAuthFailedChanged)
    Q_PROPERTY(bool sudoGateActive READ sudoGateActive NOTIFY sudoGateActiveChanged)
    Q_PROPERTY(QString lastAuthError READ lastAuthError NOTIFY sudoAuthFailedChanged)

public:
    explicit Backend(QObject *parent = nullptr);
    ~Backend() override;

    bool isInstalled() const { return m_isInstalled; }
    bool isElevated() const { return m_isElevated; }
    bool isServiceActive() const { return m_isServiceActive; }
    bool isTaskbarActive() const { return m_isTaskbarActive; }
    bool isTaskbarEnabled() const { return m_isTaskbarEnabled; }
    bool isRegistered() const { return m_isRegistered; }
    bool isConnected() const { return m_isConnected; }
    QString connectionState() const { return m_connectionState; }
    bool isConnecting() const { return m_connectionState == "connecting"; }
    bool isDisconnecting() const { return m_connectionState == "disconnecting"; }
    bool isTransitioning() const { return m_connectionState == "connecting" || m_connectionState == "disconnecting" || m_isBusy; }
    QString buttonText() const;
    QString statusText() const { return m_statusText; }
    QString currentMode() const { return m_currentMode; }
    QString modeDescription() const { return m_modeDescription; }
    QStringList availableModes() const { return m_availableModes; }
    bool isBusy() const { return m_isBusy; }
    QString lastMessage() const { return m_lastMessage; }
    bool installFailed() const { return m_installFailed; }
    QString suggestedInstallCommand() const;
    bool sudoAuthFailed() const { return m_sudoAuthFailed; }
    bool sudoGateActive() const { return m_sudoGateActive; }
    QString lastAuthError() const { return m_lastAuthError; }

    bool minimizeToTray() const { return m_minimizeToTray; }
    void setMinimizeToTray(bool value);

    bool hasShownTrayTip() const { return m_hasShownTrayTip; }
    void setHasShownTrayTip(bool value) { m_hasShownTrayTip = value; }

    Q_INVOKABLE void checkStartupState();
    Q_INVOKABLE QString distroFamily() const;
    Q_INVOKABLE bool authenticateSudo(const QString &password);
    Q_INVOKABLE bool requestPolkitAuthorization();
    Q_INVOKABLE void dismissSudoGate();
    Q_INVOKABLE void checkRegistration();
    Q_INVOKABLE void refreshStatus();
    Q_INVOKABLE void installWarp();
    Q_INVOKABLE void toggleWarp();
    Q_INVOKABLE void connectWarp();
    Q_INVOKABLE void disconnectWarp();
    Q_INVOKABLE void startService();
    Q_INVOKABLE void stopService();
    Q_INVOKABLE void stopWarpTaskbar();
    Q_INVOKABLE void enableWarpTaskbar();
    Q_INVOKABLE void setMode(const QString &mode);
    Q_INVOKABLE void registerWarp();
    Q_INVOKABLE void shutdownAndQuit();
    Q_INVOKABLE void sendNotification(const QString &title, const QString &message,
                                      const QString &urgency = "normal", const QString &icon = "network-vpn");

signals:
    void statusChanged();
    void elevationChanged();
    void registrationChanged();
    void busyChanged();
    void messageChanged();
    void installStatusChanged();
    void minimizeToTrayChanged();
    void hasShownTrayTipChanged();
    void sudoAuthFailedChanged();
    void sudoGateActiveChanged();
    void sudoGateRequested();
    void installPromptRequested();
    void servicePromptRequested();
    void registrationPromptRequested();
    void notificationRequested(const QString &title, const QString &message);

private slots:
    void refreshSudoKeepAlive();

private:
    void setBusy(bool busy);
    void setMessage(const QString &msg);
    QString executeCommand(const QString &program, const QStringList &args);
    bool checkElevation();
    bool runPrivileged(const QString &command, const QStringList &args);
    void ensurePolkitRule();
    void updateModeDescription();
    void startSudoHold();
    void stopSudoHold();

    bool m_isInstalled = false;
    bool m_isElevated = false;
    bool m_isServiceActive = false;
    bool m_isTaskbarActive = false;
    bool m_isTaskbarEnabled = false;
    bool m_isRegistered = true;
    bool m_isConnected = false;
    bool m_isBusy = false;
    bool m_installFailed = false;
    bool m_minimizeToTray = true;
    bool m_hasShownTrayTip = false;
    bool m_sudoAuthFailed = false;
    bool m_sudoGateActive = false;
    bool m_lastConnectedState = false;
    bool m_initialStatusChecked = false;

    QString m_statusText = "Checking...";
    QString m_connectionState = "disconnected";
    QString m_currentMode = "warp";
    QString m_modeDescription = "WARP full tunnel mode";
    QString m_lastMessage = "";
    QString m_sessionPassword = "";
    QString m_lastAuthError = "";

    QStringList m_availableModes;
    QTimer m_pollTimer;
    QTimer m_sudoKeepAliveTimer;
    QElapsedTimer m_transitionTimer;
};
