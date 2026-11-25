#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QProcess>

class Backend : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool isInstalled READ isInstalled NOTIFY statusChanged)
    Q_PROPERTY(bool isServiceActive READ isServiceActive NOTIFY statusChanged)
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY statusChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)
    Q_PROPERTY(QString currentMode READ currentMode NOTIFY statusChanged)
    Q_PROPERTY(QStringList availableModes READ availableModes CONSTANT)
    Q_PROPERTY(bool isBusy READ isBusy NOTIFY busyChanged)
    Q_PROPERTY(QString lastMessage READ lastMessage NOTIFY messageChanged)

public:
    explicit Backend(QObject *parent = nullptr);
    ~Backend() override = default;

    bool isInstalled() const { return m_isInstalled; }
    bool isServiceActive() const { return m_isServiceActive; }
    bool isConnected() const { return m_isConnected; }
    QString statusText() const { return m_statusText; }
    QString currentMode() const { return m_currentMode; }
    QStringList availableModes() const { return m_availableModes; }
    bool isBusy() const { return m_isBusy; }
    QString lastMessage() const { return m_lastMessage; }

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
    void busyChanged();
    void messageChanged();
    void notificationRequested(const QString &title, const QString &message);

private:
    void setBusy(bool busy);
    void setMessage(const QString &msg);
    void sendNotification(const QString &title, const QString &message);
    QString executeCommand(const QString &program, const QStringList &args);

    bool m_isInstalled = false;
    bool m_isServiceActive = false;
    bool m_isConnected = false;
    bool m_isBusy = false;

    QString m_statusText = "Checking...";
    QString m_currentMode = "Unknown";
    QString m_lastMessage = "";

    QStringList m_availableModes;
    QTimer m_pollTimer;
};
