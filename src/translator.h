#pragma once

#include <QTranslator>
#include <QHash>
#include <QJsonValue>
#include <QFileSystemWatcher>
#include <QTimer>

class Translator : public QTranslator {
    Q_OBJECT

    Q_PROPERTY(QString currentLanguage READ currentLanguage NOTIFY languageChanged)

public:
    explicit Translator(const QString &customLangFile = QString(),
                        const QString &customCatalogDir = ":/i18n",
                        QObject *parent = nullptr);
    ~Translator() override = default;

    QString currentLanguage() const { return m_currentLang; }
    QString translate(const char *context, const char *sourceText,
                      const char *disambiguation = nullptr, int n = -1) const override;

    static QString readSystemLanguage(const QString &filePath);

signals:
    void languageChanged();

private slots:
    void reloadTranslations();

private:
    QString m_langFile;
    QString m_catalogDir;
    QString m_currentLang = "en";
    QHash<QString, QString> m_catalog;

    QFileSystemWatcher m_watcher;
    QTimer m_debounce;
};
