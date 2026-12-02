#include <QtTest>
#include <QTemporaryDir>
#include <QFile>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QStandardPaths>

#include "backend.h"
#include "settings.h"
#include "theme.h"
#include "translator.h"

class WarpmanTests : public QObject {
    Q_OBJECT

private:
    QTemporaryDir m_configDir;

private slots:
    void initTestCase() {
        QVERIFY(m_configDir.isValid());
        QStandardPaths::setTestModeEnabled(true);
        qputenv("XDG_CONFIG_HOME", m_configDir.path().toUtf8());
    }

    void testBackendInitialState() {
        Backend backend;
        QVERIFY(!backend.availableModes().isEmpty());
        QVERIFY(backend.availableModes().contains("warp"));
        QVERIFY(backend.availableModes().contains("doh"));
        QVERIFY(backend.availableModes().contains("proxy"));
        QVERIFY(!backend.isBusy());
        QVERIFY(!backend.modeDescription().isEmpty());
        QVERIFY(!backend.connectionState().isEmpty());
        QVERIFY(!backend.buttonText().isEmpty());
        QCOMPARE(backend.buttonText(), QString("Connect"));
        QCOMPARE(backend.isConnecting(), false);
        QCOMPARE(backend.isDisconnecting(), false);
        QCOMPARE(backend.isTaskbarActive(), false);
        QVERIFY(backend.isTaskbarEnabled() == true || backend.isTaskbarEnabled() == false);
    }

    void testBackendModeDescription() {
        Backend backend;
        QVERIFY(backend.modeDescription().contains("WARP", Qt::CaseInsensitive));
    }

    void testInstallCommandAndTray() {
        Backend backend;
        QString family = backend.distroFamily();
        QVERIFY(!family.isEmpty());
        QVERIFY(family == "arch" || family == "fedora" || family == "debian" || family == "suse");
        QVERIFY(backend.suggestedInstallCommand().contains("cloudflare-warp"));
        QVERIFY(backend.minimizeToTray() == true || backend.minimizeToTray() == false);
        backend.setMinimizeToTray(true);
        QCOMPARE(backend.minimizeToTray(), true);
        QCOMPARE(backend.sudoAuthFailed(), false);
        QCOMPARE(backend.sudoGateActive(), false);
        QCOMPARE(backend.lastAuthError(), QString(""));
    }

    void testThemeFallback() {
        QTemporaryDir dir;
        Theme theme(dir.path());
        QCOMPARE(theme.accent(), QColor("#FFD60A"));
        QCOMPARE(theme.accentForeground(), QColor(Qt::black));
        QCOMPARE(theme.radius(), 0);
        QVERIFY(theme.background().isValid());
        QVERIFY(theme.darkerBackground().isValid());
        QVERIFY(theme.cardBackground().isValid());
        QCOMPARE(theme.fontScale(), 1.0);
        theme.increaseFont();
        QCOMPARE(theme.fontScale(), 1.1);
        theme.resetFont();
        QCOMPARE(theme.fontScale(), 1.0);
    }

    void testSettings() {
        // Verify key sequence validity for zoom controls
        QVERIFY(!QKeySequence(QKeySequence::ZoomIn).isEmpty());
        QVERIFY(!QKeySequence(QKeySequence::ZoomOut).isEmpty());
        QVERIFY(!QKeySequence("Ctrl+=").isEmpty());
        QVERIFY(!QKeySequence("Ctrl++").isEmpty());
        QVERIFY(!QKeySequence("Ctrl+-").isEmpty());
        QVERIFY(!QKeySequence("Ctrl+0").isEmpty());

        Settings settings;
        QCOMPARE(settings.textSize(), 100);
        QCOMPARE(settings.textScale(), 1.0);
        settings.increaseTextSize();
        QCOMPARE(settings.textSize(), 115);
        settings.decreaseTextSize();
        QCOMPARE(settings.textSize(), 100);
        settings.resetTextSize();
        QCOMPARE(settings.textSize(), 100);
    }

    void testThemeParseAccent() {
        QTemporaryDir dir;
        QString colorsFile = dir.filePath("colors.toml");
        QFile file(colorsFile);
        QVERIFY(file.open(QIODevice::WriteOnly | QIODevice::Text));
        file.write("accent = \"#00FF88\"\n");
        file.close();

        QString accent = Theme::parseAccent(colorsFile);
        QCOMPARE(accent, QString("#00FF88"));
    }

    void testTranslatorLanguageReading() {
        QTemporaryDir dir;
        QString langFile = dir.filePath("language");
        QFile file(langFile);
        QVERIFY(file.open(QIODevice::WriteOnly | QIODevice::Text));
        file.write("da\n");
        file.close();

        QString lang = Translator::readSystemLanguage(langFile);
        QCOMPARE(lang, QString("da"));
    }

    void testTranslatorFallback() {
        QTemporaryDir dir;
        Translator translator(dir.filePath("non_existent_lang"));
        QCOMPARE(translator.currentLanguage(), QString("en"));
        // Untranslated or missing string returns null/empty
        QVERIFY(translator.translate("Main", "UnmappedKey").isNull());
    }

    void testQmlLoadsCleanly() {
        Theme theme;
        Settings settings;
        Translator translator;
        Backend backend;
        QQmlApplicationEngine engine;
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("settings", &settings);
        engine.rootContext()->setContextProperty("translator", &translator);
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.load(QUrl("qrc:/Main.qml"));
        QVERIFY(!engine.rootObjects().isEmpty());

        QObject *root = engine.rootObjects().first();
        QVERIFY(root != nullptr);
        QCOMPARE(settings.textSize(), 100);

        QMetaObject::invokeMethod(root, "zoomText", Q_ARG(QVariant, 1));
        QCOMPARE(settings.textSize(), 115);

        QMetaObject::invokeMethod(root, "zoomText", Q_ARG(QVariant, -1));
        QCOMPARE(settings.textSize(), 100);

        QMetaObject::invokeMethod(root, "zoomText", Q_ARG(QVariant, -1));
        QCOMPARE(settings.textSize(), 85);

        QMetaObject::invokeMethod(root, "resetTextSize");
        QCOMPARE(settings.textSize(), 100);
    }
};

QTEST_MAIN(WarpmanTests)
#include "warpman_tests.moc"
