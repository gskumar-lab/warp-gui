// Theme watching follows Omacut and ledger-app (MIT).
#include "theme.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QStandardPaths>
#include <cmath>

Theme::Theme(const QString &appNameOrDir, const QString &currentDirectory, QObject *parent, const QString &hyprctl)
    : QObject(parent) {

    if (!currentDirectory.isEmpty()) {
        m_appName = appNameOrDir.isEmpty() ? QStringLiteral("warpman") : appNameOrDir;
        m_directory = currentDirectory;
    } else if (!appNameOrDir.isEmpty() && (appNameOrDir.contains(QLatin1Char('/')) || QDir(appNameOrDir).exists())) {
        m_appName = QStringLiteral("warpman");
        m_directory = appNameOrDir;
    } else {
        m_appName = appNameOrDir.isEmpty() ? QStringLiteral("warpman") : appNameOrDir;
        m_directory = QDir::homePath() + QStringLiteral("/.local/state/omarchy/current");
    }

    loadSettings();

    // Debounce watcher notifications since theme switches update multiple files
    m_debounce.setSingleShot(true);
    m_debounce.setInterval(80);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, [this] { m_debounce.start(); });
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, [this] { m_debounce.start(); });
    connect(&m_debounce, &QTimer::timeout, this, &Theme::reload);

    // Corners follow Hyprland's effective rounding
    m_hyprctl = !hyprctl.isEmpty() ? hyprctl
              : m_directory.contains(QStringLiteral(".local/state/omarchy")) && !qEnvironmentVariableIsEmpty("HYPRLAND_INSTANCE_SIGNATURE")
                  ? QStandardPaths::findExecutable(QStringLiteral("hyprctl"))
                  : QString();

    m_roundingTimeout.setSingleShot(true);
    m_roundingTimeout.setInterval(500);
    connect(&m_roundingTimeout, &QTimer::timeout, &m_roundingProcess, &QProcess::kill);
    connect(&m_roundingProcess, &QProcess::errorOccurred, this, [this] { m_roundingTimeout.stop(); });
    connect(&m_roundingProcess, &QProcess::finished, this, [this](int code, QProcess::ExitStatus status) {
        m_roundingTimeout.stop();
        const auto doc = QJsonDocument::fromJson(m_roundingProcess.readAllStandardOutput());
        const auto value = doc.object().value(QStringLiteral("int"));
        if (code != 0 || status != QProcess::NormalExit || !value.isDouble() || value.toInt(-1) < 0)
            return;
        int newRadius = value.toInt();
        if (newRadius != m_radius) {
            m_radius = newRadius;
            emit changed();
            emit themeChanged();
        }
    });

    m_roundingPoll.setInterval(1000);
    connect(&m_roundingPoll, &QTimer::timeout, this, &Theme::refreshRounding);
    if (!m_hyprctl.isEmpty())
        m_roundingPoll.start();

    reload();
}

Theme::~Theme() {
    if (m_roundingProcess.state() != QProcess::NotRunning) {
        m_roundingProcess.kill();
        m_roundingProcess.waitForFinished(1000);
    }
}

void Theme::setFontScale(qreal scale) {
    qreal clamped = std::clamp(scale, 0.85, 1.50);
    if (qFuzzyCompare(m_fontScale, clamped))
        return;
    m_fontScale = clamped;
    saveSettings();
    emit changed();
    emit themeChanged();
}

void Theme::increaseFont() {
    setFontScale(m_fontScale + 0.10);
}

void Theme::decreaseFont() {
    setFontScale(m_fontScale - 0.10);
}

void Theme::resetFont() {
    setFontScale(1.0);
}

void Theme::loadSettings() {
    QSettings settings(QSettings::IniFormat, QSettings::UserScope,
                       QStringLiteral("warpman"), QStringLiteral("warpman"));
    m_fontScale = settings.value(QStringLiteral("ui/textSize"), 100).toInt() / 100.0;
    if (m_fontScale < 0.80 || m_fontScale > 1.60)
        m_fontScale = 1.0;
}

void Theme::saveSettings() {
    QSettings settings(QSettings::IniFormat, QSettings::UserScope,
                       QStringLiteral("warpman"), QStringLiteral("warpman"));
    settings.setValue(QStringLiteral("ui/textSize"), qRound(m_fontScale * 100));
}

void Theme::refreshRounding() {
    if (m_hyprctl.isEmpty() || m_roundingProcess.state() != QProcess::NotRunning)
        return;
    m_roundingProcess.start(m_hyprctl, {QStringLiteral("-j"), QStringLiteral("getoption"),
                                        QStringLiteral("decoration:rounding")});
    m_roundingTimeout.start();
}

QColor Theme::readColor(const QString &path, const QString &key) {
    QFile file(path);
    if (file.open(QIODevice::ReadOnly)) {
        const QRegularExpression expression(
            QStringLiteral(R"(^\s*%1\s*=\s*["'](#[0-9a-fA-F]{6})["'])")
                .arg(QRegularExpression::escape(key)),
            QRegularExpression::MultilineOption);
        const auto match = expression.match(QString::fromUtf8(file.readAll()));
        if (match.hasMatch())
            return QColor(match.captured(1));
    }
    return {};
}

// Black or white, whichever reads on the accent (WCAG relative luminance).
QColor Theme::accentForeground() const {
    auto linear = [](double v) { return v <= .04045 ? v / 12.92 : std::pow((v + .055) / 1.055, 2.4); };
    const double luminance = .2126 * linear(m_accent.redF()) + .7152 * linear(m_accent.greenF()) + .0722 * linear(m_accent.blueF());
    return luminance > .179 ? QColor(Qt::black) : QColor(Qt::white);
}

QColor Theme::border() const {
    if (m_border.isValid())
        return m_border;
    return QColor(m_foreground.red(), m_foreground.green(), m_foreground.blue(), 30);
}

QString Theme::parseAccent(const QString &filePath) {
    QColor c = readColor(filePath, QStringLiteral("accent"));
    return c.isValid() ? c.name().toUpper() : QStringLiteral("#FFD60A");
}

void Theme::reload() {
    refreshRounding();

    const auto paths = m_watcher.files() + m_watcher.directories();
    if (!paths.isEmpty())
        m_watcher.removePaths(paths);

    // Watch ancestors up to existing path to survive live theme symlink updates
    QString ancestor = m_directory;
    while (!QFileInfo::exists(ancestor) && ancestor != QStringLiteral("/"))
        ancestor = QFileInfo(ancestor).absolutePath();

    QStringList candidates{ancestor,
                           QFileInfo(ancestor).absolutePath(),
                           m_directory,
                           m_directory + QStringLiteral("/theme"),
                           m_directory + QStringLiteral("/theme/colors.toml")};
    candidates.removeDuplicates();
    for (const auto &path : candidates) {
        if (QFileInfo::exists(path))
            m_watcher.addPath(path);
    }

    const QString colors = m_directory + QStringLiteral("/theme/colors.toml");
    bool dirty = false;
    auto apply = [&dirty](QColor &target, const QColor &value) {
        if (value.isValid() && target != value) {
            target = value;
            dirty = true;
        }
    };

    apply(m_accent, readColor(colors, QStringLiteral("accent")));
    apply(m_background, readColor(colors, QStringLiteral("background")));
    apply(m_darkerBackground, readColor(colors, QStringLiteral("darker_background")));
    apply(m_panel, readColor(colors, QStringLiteral("lighter_background")));
    apply(m_foreground, readColor(colors, QStringLiteral("foreground")));
    apply(m_muted, readColor(colors, QStringLiteral("muted")));
    apply(m_red, readColor(colors, QStringLiteral("red")));
    apply(m_green, readColor(colors, QStringLiteral("green")));
    apply(m_yellow, readColor(colors, QStringLiteral("yellow")));
    apply(m_blue, readColor(colors, QStringLiteral("blue")));
    apply(m_border, readColor(colors, QStringLiteral("border")));
    apply(m_selection, readColor(colors, QStringLiteral("selection")));

    QFile file(colors);
    if (file.open(QIODevice::ReadOnly)) {
        const QString content = QString::fromUtf8(file.readAll());
        static const QRegularExpression modeRe(QStringLiteral(R"(^\s*mode\s*=\s*["']([^"']+)["'])"),
                                               QRegularExpression::MultilineOption);
        auto m = modeRe.match(content);
        if (m.hasMatch())
            m_mode = m.captured(1);
    }

    if (dirty) {
        emit changed();
        emit themeChanged();
    }
}
