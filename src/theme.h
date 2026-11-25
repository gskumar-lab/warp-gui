#pragma once

#include <QObject>
#include <QString>
#include <QFileSystemWatcher>
#include <QTimer>

class Theme : public QObject {
    Q_OBJECT

    Q_PROPERTY(QString accent READ accent NOTIFY themeChanged)
    Q_PROPERTY(QString accentForeground READ accentForeground NOTIFY themeChanged)
    Q_PROPERTY(int radius READ radius NOTIFY themeChanged)

public:
    explicit Theme(const QString &customDir = QString(), QObject *parent = nullptr);
    ~Theme() override = default;

    QString accent() const { return m_accent; }
    QString accentForeground() const { return m_accentForeground; }
    int radius() const { return m_radius; }

    static QString parseAccent(const QString &filePath);

signals:
    void themeChanged();

private slots:
    void updateTheme();
    void updateRounding();

private:
    QString m_themeDir;
    QString m_accent = "#FFD60A";
    QString m_accentForeground = "black";
    int m_radius = 0;

    QFileSystemWatcher m_watcher;
    QTimer m_debounceTimer;
    QTimer m_roundingTimer;
};
