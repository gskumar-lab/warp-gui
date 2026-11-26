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
 *
 * Exposes QColor properties to QML so that Qt.rgba(theme.foreground.r, ...)
 * and WCAG contrast calculations work seamlessly across all components.
 */
class Theme : public QObject {
    Q_OBJECT

    // Mode & State
    Q_PROPERTY(QString mode READ mode NOTIFY changed)
    Q_PROPERTY(bool isDark READ isDark NOTIFY changed)

    // Primary Accents
    Q_PROPERTY(QColor accent READ accent NOTIFY changed)
    Q_PROPERTY(QColor accentForeground READ accentForeground NOTIFY changed)

    // Backgrounds & Surfaces
    Q_PROPERTY(QColor background READ background NOTIFY changed)
    Q_PROPERTY(QColor darkBackground READ darkBackground NOTIFY changed)
    Q_PROPERTY(QColor darkerBackground READ darkerBackground NOTIFY changed)
    Q_PROPERTY(QColor panel READ panel NOTIFY changed)
    Q_PROPERTY(QColor cardBackground READ cardBackground NOTIFY changed)

    // Text & Chrome
    Q_PROPERTY(QColor foreground READ foreground NOTIFY changed)
    Q_PROPERTY(QColor muted READ muted NOTIFY changed)
    Q_PROPERTY(QColor border READ border NOTIFY changed)
    Q_PROPERTY(QColor selection READ selection NOTIFY changed)

    // Semantic Colors
    Q_PROPERTY(QColor red READ red NOTIFY changed)
    Q_PROPERTY(QColor green READ green NOTIFY changed)
    Q_PROPERTY(QColor yellow READ yellow NOTIFY changed)
    Q_PROPERTY(QColor blue READ blue NOTIFY changed)

    // Geometry & Typography
    Q_PROPERTY(int radius READ radius NOTIFY changed)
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
    QColor accent() const { return m_accent; }
    QColor accentForeground() const;

    QColor background() const { return m_background; }
    QColor darkBackground() const { return m_darkerBackground; }
    QColor darkerBackground() const { return m_darkerBackground; }
    QColor panel() const { return m_panel; }
    QColor cardBackground() const { return m_panel; }

    QColor foreground() const { return m_foreground; }
    QColor muted() const { return m_muted; }
    QColor border() const;
    QColor selection() const { return m_selection.isValid() ? m_selection : m_accent; }

    QColor red() const { return m_red; }
    QColor green() const { return m_green; }
    QColor yellow() const { return m_yellow; }
    QColor blue() const { return m_blue; }

    // Hyprland Rounding
    int radius() const { return m_radius; }

    // Font Scaling
    qreal fontScale() const { return m_fontScale; }
    int fontScalePercent() const { return qRound(m_fontScale * 100); }
    void setFontScale(qreal scale);

    Q_INVOKABLE int scaleFont(int baseSize, qreal scale = 0) const {
        qreal s = (scale > 0) ? scale : m_fontScale;
        return std::max(9, qRound(baseSize * s));
    }

    Q_INVOKABLE void increaseFont();
    Q_INVOKABLE void decreaseFont();
    Q_INVOKABLE void resetFont();

    static QColor readColor(const QString &path, const QString &key);
    static QString parseAccent(const QString &filePath);

signals:
    void changed();
    void themeChanged();

private slots:
    void reload();
    void refreshRounding();

private:
    void loadSettings();
    void saveSettings();

    QString m_appName;
    QString m_directory;

    // Palette state with deliberate defaults
    QString m_mode = QStringLiteral("dark");
    QColor m_accent = QColor(QStringLiteral("#FFD60A"));
    QColor m_background = QColor(QStringLiteral("#0e0e10"));
    QColor m_darkerBackground = QColor(QStringLiteral("#08080a"));
    QColor m_panel = QColor(QStringLiteral("#1a1a1f"));
    QColor m_foreground = QColor(QStringLiteral("#e8e8ea"));
    QColor m_muted = QColor(QStringLiteral("#8a8a90"));
    QColor m_border;
    QColor m_selection;

    QColor m_red = QColor(QStringLiteral("#f38ba8"));
    QColor m_green = QColor(QStringLiteral("#a6e3a1"));
    QColor m_yellow = QColor(QStringLiteral("#f9e2af"));
    QColor m_blue = QColor(QStringLiteral("#89b4fa"));

    qreal m_fontScale = 1.0;

    QFileSystemWatcher m_watcher;
    QTimer m_debounce;
    QString m_hyprctl;
    int m_radius = 0;
    QProcess m_roundingProcess;
    QTimer m_roundingPoll, m_roundingTimeout;
};
