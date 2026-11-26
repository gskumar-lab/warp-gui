#pragma once

#include <QColor>
#include <QFileSystemWatcher>
#include <QObject>
#include <QProcess>
#include <QSettings>
#include <QTimer>
#include <algorithm>

/**
 * @brief Live Omarchy Theme and Desktop Design System integration.
 *
 * Synchronizes in real-time with:
 *  1. Omarchy colors: ~/.local/state/omarchy/current/theme/colors.toml
 *  2. Hyprland corner rounding: hyprctl -j getoption decoration:rounding
 *  3. User typography preference: QSettings persisted font scale (zoom)
 *
 * Provides WCAG compliant contrast calculation for accent foregrounds,
 * dark/light mode detection, and semantic status colors.
 */
class Theme : public QObject {
    Q_OBJECT

    // Mode & State
    Q_PROPERTY(QString mode READ mode NOTIFY changed)
    Q_PROPERTY(bool isDark READ isDark NOTIFY changed)

    // Primary Accents
    Q_PROPERTY(QString accent READ accent NOTIFY themeChanged)
    Q_PROPERTY(QString accentForeground READ accentForeground NOTIFY themeChanged)

    // Backgrounds & Surfaces
    Q_PROPERTY(QString background READ background NOTIFY changed)
    Q_PROPERTY(QString darkBackground READ darkBackground NOTIFY changed)
    Q_PROPERTY(QString darkerBackground READ darkerBackground NOTIFY changed)
    Q_PROPERTY(QString panel READ panel NOTIFY changed)
    Q_PROPERTY(QString cardBackground READ cardBackground NOTIFY changed)

    // Text & Chrome
    Q_PROPERTY(QString foreground READ foreground NOTIFY changed)
    Q_PROPERTY(QString muted READ muted NOTIFY changed)
    Q_PROPERTY(QString border READ border NOTIFY changed)
    Q_PROPERTY(QString selection READ selection NOTIFY changed)

    // Semantic Colors
    Q_PROPERTY(QString red READ red NOTIFY changed)
    Q_PROPERTY(QString green READ green NOTIFY changed)
    Q_PROPERTY(QString yellow READ yellow NOTIFY changed)
    Q_PROPERTY(QString blue READ blue NOTIFY changed)

    // Geometry & Typography
    Q_PROPERTY(int radius READ radius NOTIFY themeChanged)
    Q_PROPERTY(qreal fontScale READ fontScale WRITE setFontScale NOTIFY changed)
    Q_PROPERTY(int fontScalePercent READ fontScalePercent NOTIFY changed)

public:
    explicit Theme(const QString &appNameOrDir = QStringLiteral("warpman"),
                   const QString &currentDirectory = {},
                   QObject *parent = nullptr,
                   const QString &hyprctl = {});
    ~Theme() override;

    // Mode
    QString mode() const { return m_mode; }
    bool isDark() const { return m_mode != QStringLiteral("light"); }

    // Colors
    QString accent() const { return m_accent; }
    QString accentForeground() const;

    QString background() const { return m_background; }
    QString darkBackground() const { return m_darkBackground; }
    QString darkerBackground() const { return m_darkerBackground; }
    QString panel() const { return m_cardBackground; }
    QString cardBackground() const { return m_cardBackground; }

    QString foreground() const { return m_foreground; }
    QString muted() const { return m_muted; }
    QString border() const { return m_border; }
    QString selection() const { return m_selection; }

    QString red() const { return m_red; }
    QString green() const { return m_green; }
    QString yellow() const { return m_yellow; }
    QString blue() const { return m_blue; }

    // Hyprland Rounding
    int radius() const { return m_radius; }

    // Font Scaling
    qreal fontScale() const { return m_fontScale; }
    int fontScalePercent() const { return qRound(m_fontScale * 100); }
    void setFontScale(qreal scale);

    Q_INVOKABLE int scaleFont(int baseSize, qreal scale = 0) const {
        qreal s = (scale > 0) ? scale : m_fontScale;
        return std::max(8, qRound(baseSize * s));
    }

    Q_INVOKABLE void increaseFont();
    Q_INVOKABLE void decreaseFont();
    Q_INVOKABLE void resetFont();

    static QString parseAccent(const QString &filePath);

signals:
    void changed();
    void themeChanged();

private slots:
    void reload();
    void refreshRounding();

private:
    void loadColors(const QString &path);
    void loadSettings();
    void saveSettings();

    QString m_appName;
    QString m_directory;

    // Palette state with deliberate defaults
    QString m_mode = QStringLiteral("dark");
    QString m_accent = QStringLiteral("#FFD60A");
    QString m_background = QStringLiteral("#16161e");
    QString m_darkBackground = QStringLiteral("#121218");
    QString m_darkerBackground = QStringLiteral("#0c0c10");
    QString m_cardBackground = QStringLiteral("#1e1e28");
    QString m_foreground = QStringLiteral("#cdd6f4");
    QString m_muted = QStringLiteral("#6c7086");
    QString m_border = QStringLiteral("#45475a");
    QString m_selection = QStringLiteral("#45475a");

    QString m_red = QStringLiteral("#f38ba8");
    QString m_green = QStringLiteral("#a6e3a1");
    QString m_yellow = QStringLiteral("#f9e2af");
    QString m_blue = QStringLiteral("#89b4fa");

    qreal m_fontScale = 1.0;

    QFileSystemWatcher m_watcher;
    QTimer m_debounce;
    QString m_hyprctl;
    int m_radius = 0;
    QProcess m_roundingProcess;
    QTimer m_roundingPoll, m_roundingTimeout;
};
