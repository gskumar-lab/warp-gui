#include <QApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QUrl>

#include "backend.h"
#include "settings.h"
#include "theme.h"
#include "translator.h"

int main(int argc, char *argv[]) {
    QApplication app(argc, argv);
    app.setApplicationName("warpman");
    app.setApplicationVersion("1.1.5");
    app.setDesktopFileName("warpman");
    app.setWindowIcon(QIcon::fromTheme("warpman", QIcon(":/warpman.svg")));

    QQuickStyle::setStyle("Material");

    Translator translator;
    app.installTranslator(&translator);

    Theme theme;
    Settings settings;
    Backend backend;

    QQmlApplicationEngine engine;
    QObject::connect(&translator, &Translator::languageChanged, &engine, &QQmlEngine::retranslate);

    engine.rootContext()->setContextProperty("translator", &translator);
    engine.rootContext()->setContextProperty("theme", &theme);
    engine.rootContext()->setContextProperty("settings", &settings);
    engine.rootContext()->setContextProperty("backend", &backend);

    engine.load(QUrl("qrc:/Main.qml"));
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }

    return app.exec();
}
