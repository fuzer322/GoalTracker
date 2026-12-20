#include <QDirIterator>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>

#include "DatabaseManager.h"
#include "ReminderManager.h"

int main(int argc, char* argv[]) {
    QGuiApplication app(argc, argv);

    app.setOrganizationName("fuzer322");
    app.setApplicationName("GoalTracker");

    DatabaseManager::instance()->initDatabase();
    ReminderManager::instance()->start();

    QQuickStyle::setStyle("Basic");
    QDirIterator it(":/GoalTracker/fonts", {"*.ttf"}, QDir::Files);
    QString fontFamily;

    while (it.hasNext()) {
        int id = QFontDatabase::addApplicationFont(it.next());
        if (id != -1 && fontFamily.isEmpty()) fontFamily = QFontDatabase::applicationFontFamilies(id).at(0);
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
