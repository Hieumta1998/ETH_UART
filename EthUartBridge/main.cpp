#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include "bridgebackend.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    // Thiet lap giao dien Material Design (Dark Mode)
    QQuickStyle::setStyle("Material");

    // Dang ky class C++ de QML hieu
    // Ten module: com.mycompany.hardware
    // Ten class trong QML: BridgeBackend
    qmlRegisterType<BridgeBackend>("com.mycompany.hardware", 1, 0, "BridgeBackend");

    QQmlApplicationEngine engine;
    const QUrl url(QStringLiteral("qrc:/main.qml"));

    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
                         if (!obj && url == objUrl)
                             QCoreApplication::exit(-1);
                     }, Qt::QueuedConnection);

    engine.load(url);

    return app.exec();
}
