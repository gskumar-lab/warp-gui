QT += core gui quick quickcontrols2 testlib dbus widgets
CONFIG += c++17 testcase
TARGET = warpman_tests
TEMPLATE = app

INCLUDEPATH += ../src

HEADERS += ../src/backend.h ../src/settings.h ../src/theme.h ../src/translator.h
SOURCES += warpman_tests.cpp ../src/backend.cpp ../src/settings.cpp ../src/theme.cpp ../src/translator.cpp
RESOURCES += ../src/resources.qrc
