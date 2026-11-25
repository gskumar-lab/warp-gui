#include "translator.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QGuiApplication>

Translator::Translator(const QString &customLangFile, const QString &customCatalogDir, QObject *parent)
    : QTranslator(parent),
      m_catalogDir(customCatalogDir) {

    if (!customLangFile.isEmpty()) {
        m_langFile = customLangFile;
    } else {
        m_langFile = QDir::homePath() + "/.config/omarchy/language";
    }

    m_debounce.setSingleShot(true);
    m_debounce.setInterval(100);
    connect(&m_debounce, &QTimer::timeout, this, &Translator::reloadTranslations);

    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, [this]() {
        m_debounce.start();
    });
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, [this]() {
        m_debounce.start();
    });

    reloadTranslations();
}

QString Translator::readSystemLanguage(const QString &filePath) {
    QFile file(filePath);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return "en";
    }
    QString lang = QString::fromUtf8(file.readLine()).trimmed();
    return lang.isEmpty() ? "en" : lang;
}

QString Translator::translate(const char *, const char *sourceText, const char *, int) const {
    if (!sourceText) return QString();
    QString key = QString::fromUtf8(sourceText);
    if (m_catalog.contains(key)) {
        return m_catalog.value(key);
    }
    return QString(); // Fallback to English original
}

void Translator::reloadTranslations() {
    QStringList paths = m_watcher.files() + m_watcher.directories();
    if (!paths.isEmpty()) {
        m_watcher.removePaths(paths);
    }

    if (QFile::exists(m_langFile)) {
        m_watcher.addPath(m_langFile);
    }
    QString parentDir = QFileInfo(m_langFile).absolutePath();
    if (QDir(parentDir).exists()) {
        m_watcher.addPath(parentDir);
    }

    QString lang = readSystemLanguage(m_langFile);
    if (lang != m_currentLang || m_catalog.isEmpty()) {
        m_currentLang = lang;
        m_catalog.clear();

        // Load translation file
        QString catalogPath = m_catalogDir + "/" + m_currentLang + ".json";
        QFile file(catalogPath);
        if (file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            auto doc = QJsonDocument::fromJson(file.readAll());
            auto obj = doc.object();
            for (auto it = obj.begin(); it != obj.end(); ++it) {
                if (it.value().isString()) {
                    m_catalog.insert(it.key(), it.value().toString());
                }
            }
        }
        emit languageChanged();
    }
}
