#include "theme.h"

#include <QColor>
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

    // Dynamic rounding queries hyprctl if available. Without Hyprland or if rounding
    // is set to 0, corners stay sharp according to desktop rules.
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
    qreal clamped = std::clamp(scale, 0.80, 1.60);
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
    QSettings settings(QStringLiteral("omarchy"), m_appName.isEmpty() ? QStringLiteral("warpman") : m_appName);
    m_fontScale = settings.value(QStringLiteral("ui/fontScale"), 1.0).toReal();
    if (m_fontScale <= 0.5 || m_fontScale >= 2.5)
        m_fontScale = 1.0;
}

void Theme::saveSettings() {
    QSettings settings(QStringLiteral("omarchy"), m_appName.isEmpty() ? QStringLiteral("warpman") : m_appName);
    settings.setValue(QStringLiteral("ui/fontScale"), m_fontScale);
}

void Theme::refreshRounding() {
    if (m_hyprctl.isEmpty() || m_roundingProcess.state() != QProcess::NotRunning)
        return;
    m_roundingProcess.start(m_hyprctl, {QStringLiteral("-j"), QStringLiteral("getoption"),
                                        QStringLiteral("decoration:rounding")});
    m_roundingTimeout.start();
}

void Theme::loadColors(const QString &path) {
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return;

    const QString content = QString::fromUtf8(file.readAll());
    static const QRegularExpression re(QStringLiteral(R"(^\s*([a-zA-Z0-9_]+)\s*=\s*["']([^"']+)["'])"),
                                       QRegularExpression::MultilineOption);
    auto it = re.globalMatch(content);
    QMap<QString, QString> map;
    while (it.hasNext()) {
        auto m = it.next();
        map[m.captured(1)] = m.captured(2);
    }

    if (map.contains(QStringLiteral("mode")))
        m_mode = map.value(QStringLiteral("mode"));
    if (map.contains(QStringLiteral("accent")))
        m_accent = map.value(QStringLiteral("accent"));
    if (map.contains(QStringLiteral("background")))
        m_background = map.value(QStringLiteral("background"));
    if (map.contains(QStringLiteral("dark_background")))
        m_darkBackground = map.value(QStringLiteral("dark_background"));
    if (map.contains(QStringLiteral("darker_background")))
        m_darkerBackground = map.value(QStringLiteral("darker_background"));
    if (map.contains(QStringLiteral("lighter_background")))
        m_cardBackground = map.value(QStringLiteral("lighter_background"));
    else if (map.contains(QStringLiteral("panel")))
        m_cardBackground = map.value(QStringLiteral("panel"));

    if (map.contains(QStringLiteral("foreground")))
        m_foreground = map.value(QStringLiteral("foreground"));
    if (map.contains(QStringLiteral("muted")))
        m_muted = map.value(QStringLiteral("muted"));

    if (map.contains(QStringLiteral("selection"))) {
        m_selection = map.value(QStringLiteral("selection"));
        m_border = m_selection;
    }
    if (map.contains(QStringLiteral("border")))
        m_border = map.value(QStringLiteral("border"));

    if (map.contains(QStringLiteral("red")))
        m_red = map.value(QStringLiteral("red"));
    if (map.contains(QStringLiteral("green")))
        m_green = map.value(QStringLiteral("green"));
    if (map.contains(QStringLiteral("yellow")))
        m_yellow = map.value(QStringLiteral("yellow"));
    if (map.contains(QStringLiteral("blue")))
        m_blue = map.value(QStringLiteral("blue"));
}

QString Theme::accentForeground() const {
    const QColor c(m_accent);
    auto linear = [](double v) { return v <= .04045 ? v / 12.92 : std::pow((v + .055) / 1.055, 2.4); };
    const double luminance = .2126 * linear(c.redF()) + .7152 * linear(c.greenF()) + .0722 * linear(c.blueF());
    return luminance > .179 ? QStringLiteral("#000000") : QStringLiteral("#ffffff");
}

QString Theme::parseAccent(const QString &filePath) {
    QFile file(filePath);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return QStringLiteral("#FFD60A");
    }

    QString content = QString::fromUtf8(file.readAll());
    static const QRegularExpression re(QStringLiteral(R"(accent\s*=\s*["'](#[0-9a-fA-F]{6})["'])"));
    auto match = re.match(content);
    if (match.hasMatch()) {
        return match.captured(1);
    }
    return QStringLiteral("#FFD60A");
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

    loadColors(m_directory + QStringLiteral("/theme/colors.toml"));
    emit changed();
    emit themeChanged();
}
