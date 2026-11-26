#include <QtTest>
#include <QTemporaryDir>
#include <QFile>
#include <QQmlApplicationEngine>
#include <QQmlContext>

#include "backend.h"
#include "theme.h"
#include "translator.h"

class WarpmanTests : public QObject {
    Q_OBJECT

private slots:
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
    }

    void testBackendModeDescription() {
        Backend backend;
        QVERIFY(backend.modeDescription().contains("WARP", Qt::CaseInsensitive));
    }

    void testInstallCommandAndTray() {
        Backend backend;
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
        QCOMPARE(theme.accent(), QString("#FFD60A"));
        QVERIFY(theme.accentForeground() == QString("#000000") || theme.accentForeground() == QString("black"));
        QCOMPARE(theme.radius(), 0);
        QVERIFY(!theme.background().isEmpty());
        QVERIFY(!theme.darkerBackground().isEmpty());
        QVERIFY(!theme.cardBackground().isEmpty());
        QCOMPARE(theme.fontScale(), 1.0);
        theme.increaseFont();
        QCOMPARE(theme.fontScale(), 1.1);
        theme.resetFont();
        QCOMPARE(theme.fontScale(), 1.0);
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
        QQmlApplicationEngine engine;
        Theme theme;
        Translator translator;
        Backend backend;
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("translator", &translator);
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.load(QUrl("qrc:/Main.qml"));
        QVERIFY(!engine.rootObjects().isEmpty());
    }
};

QTEST_MAIN(WarpmanTests)
#include "warpman_tests.moc"
