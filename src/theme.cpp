#include "theme.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QColor>
#include <QProcess>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <cmath>

Theme::Theme(const QString &customDir, QObject *parent)
    : QObject(parent) {

    if (!customDir.isEmpty()) {
        m_themeDir = customDir;
    } else {
        m_themeDir = QDir::homePath() + "/.local/state/omarchy/current";
    }

    m_debounceTimer.setSingleShot(true);
    m_debounceTimer.setInterval(100);
    connect(&m_debounceTimer, &QTimer::timeout, this, &Theme::updateTheme);

    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, [this]() {
        m_debounceTimer.start();
    });
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, [this]() {
        m_debounceTimer.start();
    });

    connect(&m_roundingTimer, &QTimer::timeout, this, &Theme::updateRounding);
    m_roundingTimer.setInterval(1500);
    m_roundingTimer.start();

    updateTheme();
    updateRounding();
}

QString Theme::parseAccent(const QString &filePath) {
    QFile file(filePath);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return "#FFD60A";
    }

    QString content = QString::fromUtf8(file.readAll());
    QRegularExpression re(R"re(accent\s*=\s*["'](#[0-9a-fA-F]{6})["'])re");
    auto match = re.match(content);
    if (match.hasMatch()) {
        return match.captured(1);
    }
    return "#FFD60A";
}

void Theme::updateRounding() {
    if (qEnvironmentVariableIsEmpty("HYPRLAND_INSTANCE_SIGNATURE")) {
        return;
    }

    QProcess proc;
    proc.start("hyprctl", {"-j", "getoption", "decoration:rounding"});
    if (proc.waitForFinished(500) && proc.exitCode() == 0) {
        auto doc = QJsonDocument::fromJson(proc.readAllStandardOutput());
        int r = doc.object().value("int").toInt(0);
        if (r != m_radius) {
            m_radius = r;
            emit themeChanged();
        }
    }
}

void Theme::updateTheme() {
    QString colorsFile = m_themeDir + "/theme/colors.toml";
    QString accentColor = parseAccent(colorsFile);

    // Watch files and parent directories
    QStringList existingPaths = m_watcher.files() + m_watcher.directories();
    if (!existingPaths.isEmpty()) {
        m_watcher.removePaths(existingPaths);
    }

    if (QFile::exists(colorsFile)) {
        m_watcher.addPath(colorsFile);
    }
    if (QDir(m_themeDir + "/theme").exists()) {
        m_watcher.addPath(m_themeDir + "/theme");
    }

    if (accentColor != m_accent) {
        m_accent = accentColor;
        QColor col(m_accent);
        // Relative luminance calculation
        double lum = 0.2126 * col.redF() + 0.7152 * col.greenF() + 0.0722 * col.blueF();
        m_accentForeground = (lum > 0.4) ? "black" : "white";
        emit themeChanged();
    }
}
