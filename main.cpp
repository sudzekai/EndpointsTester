#include "highlight.h"
#include <QQuickTextDocument>
#include <QIcon>

#include "client.h"
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName("Sudzekai");
    app.setApplicationName("EndpointsTester");
    app.setWindowIcon(QIcon(":/qt/qml/Tester/assets/endpoint.svg"));
    QQuickStyle::setStyle("Basic");
    Client client;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("client", &client);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated, [](QObject *root) {
        if (!root)
            return;
        for (auto editor : root->findChildren<QObject *>("jsonEditor")) {
            auto doc = editor->property("textDocument").value<QQuickTextDocument *>();
            if (doc) {
                auto highlighter = new JsonHighlighter(doc->textDocument());
                highlighter->setDark(root->property("dark").toBool());
                QObject::connect(root, SIGNAL(darkChanged()), highlighter, SLOT(updateTheme()));
            }
        }
    });
    engine.loadFromModule("Tester", "Main");
    return engine.rootObjects().isEmpty() ? 1 : app.exec();
}
