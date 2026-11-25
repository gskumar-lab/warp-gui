#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QProcess>

class Backend : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool isInstalled READ isInstalled NOTIFY statusChanged)
    Q_PROPERTY(bool isElevated READ isElevated NOTIFY elevationChanged)
    Q_PROPERTY(bool isServiceActive READ isServiceActive NOTIFY statusChanged)
    Q_PROPERTY(bool isRegistered READ isRegistered NOTIFY registrationChanged)
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY statusChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)
    Q_PROPERTY(QString currentMode READ currentMode NOTIFY statusChanged)
    Q_PROPERTY(QString modeDescription READ modeDescription NOTIFY statusChanged)
    Q_PROPERTY(QStringList availableModes READ availableModes CONSTANT)
    Q_PROPERTY(bool isBusy READ isBusy NOTIFY busyChanged)
    Q_PROPERTY(QString lastMessage READ lastMessage NOTIFY messageChanged)

public:
    explicit Backend(QObject *parent = nullptr);
    ~Backend() override = default;

    bool isInstalled() const { return m_isInstalled; }
    bool isElevated() const { return m_isElevated; }
    bool isServiceActive() const { return m_isServiceActive; }
    bool isRegistered() const { return m_isRegistered; }
    bool isConnected() const { return m_isConnected; }
    QString statusText() const { return m_statusText; }
    QString currentMode() const { return m_currentMode; }
    QString modeDescription() const { return m_modeDescription; }
    QStringList availableModes() const { return m_availableModes; }
    bool isBusy() const { return m_isBusy; }
    QString lastMessage() const { return m_lastMessage; }

    Q_INVOKABLE void requestElevation();
    Q_INVOKABLE void checkStartupState();
    Q_INVOKABLE void checkRegistration();
    Q_INVOKABLE void refreshStatus();
    Q_INVOKABLE void toggleWarp();
    Q_INVOKABLE void connectWarp();
    Q_INVOKABLE void disconnectWarp();
    Q_INVOKABLE void startService();
    Q_INVOKABLE void stopService();
    Q_INVOKABLE void setMode(const QString &mode);
    Q_INVOKABLE void registerWarp();

signals:
    void statusChanged();
    void elevationChanged();
    void registrationChanged();
    void busyChanged();
    void messageChanged();
    void servicePromptRequested();
    void registrationPromptRequested();
    void notificationRequested(const QString &title, const QString &message);

private:
    void setBusy(bool busy);
    void setMessage(const QString &msg);
    void sendNotification(const QString &title, const QString &message);
    QString executeCommand(const QString &program, const QStringList &args);
    bool checkElevation();
    void updateModeDescription();

    bool m_isInstalled = false;
    bool m_isElevated = false;
    bool m_isServiceActive = false;
    bool m_isRegistered = true;
    bool m_isConnected = false;
    bool m_isBusy = false;

    QString m_statusText = "Checking...";
    QString m_currentMode = "warp";
    QString m_modeDescription = "WARP full tunnel mode";
    QString m_lastMessage = "";

    QStringList m_availableModes;
    QTimer m_pollTimer;
};
