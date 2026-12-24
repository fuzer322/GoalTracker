#include <QDirIterator>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QtPlugin>

#include "DatabaseManager.h"

#if defined(QT_STATIC)
Q_IMPORT_PLUGIN(QSQLiteDriverPlugin)
#endif

int main(int argc, char* argv[]) {
    QGuiApplication app(argc, argv);

    app.setWindowIcon(QIcon(":/GoalTracker/svg/appicon.svg"));
    app.setOrganizationName("fuzer322");
    app.setApplicationName("GoalTracker");

    if (!DatabaseManager::instance()->initDatabase()) {
        return -1;
    }

    QQuickStyle::setStyle("Basic");
    QDirIterator it(":/GoalTracker/fonts", {"*.ttf", "*.otf"}, QDir::Files);
    QString fontFamily;

    while (it.hasNext()) {
        int id = QFontDatabase::addApplicationFont(it.next());
        if (id != -1 && fontFamily.isEmpty()) {
            fontFamily = QFontDatabase::applicationFontFamilies(id).at(0);
        }
    }

    if (!fontFamily.isEmpty()) {
        QFont font(fontFamily);
        font.setWeight(QFont::Medium);
        app.setFont(font);
    }

    QQmlApplicationEngine engine;
    const QUrl url(QStringLiteral("qrc:/GoalTracker/qml/Main.qml"));
    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreated, &app,
        [url](QObject* obj, const QUrl& objUrl) {
            if (!obj && url == objUrl) QCoreApplication::exit(-1);
        },
        Qt::QueuedConnection);
    engine.load(url);

    return QGuiApplication::exec();
}
