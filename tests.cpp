#include "client.h"
#include <QCoreApplication>
#include <QTcpServer>
#include <QTcpSocket>
#include <QFile>
#include <QRegularExpression>
#include <QEventLoop>
#include <QUrl>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    QTcpServer server;
    if (!server.listen(QHostAddress::LocalHost))
        return 1;
    Client client;
    QEventLoop loop;
    int status = -1;
    QString response;
    QObject::connect(&client, &Client::completed, [&](int code, QString message, QString, QString data) {
        status = code;
        response = data;
        if (!code)
            qInfo() << message;
        loop.quit();
    });
    QFile file(QString::fromLocal8Bit(argv[1]));
    if (!file.open(QFile::ReadOnly))
        return 2;
    auto methods = QString::fromUtf8(file.readAll()).section("property var methods: \"", 1).section('"', 0, 0).split(' ');
    if (methods.size() != 39)
        return 3;
    methods << "my-Verb+1";
    QByteArray received;
    QObject::connect(&server, &QTcpServer::newConnection, [&] {
        auto socket = server.nextPendingConnection();
        QObject::connect(socket, &QTcpSocket::readyRead, [&, socket] {
            received += socket->readAll();
            if (!received.contains("\r\n\r\n"))
                return;
            if (received.startsWith("my-") && !received.endsWith("test"))
                return;
            socket->write("HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\n"
                          + QByteArray(received.startsWith("HEAD ") ? "" : "ok"));
            socket->disconnectFromHost();
        });
    });
    QString url = QString("http://127.0.0.1:%1/test?q=1").arg(server.serverPort());
    for (auto method : methods) {
        received.clear();
        status = -1;
        client.send(method, url, "X-Test: value", method.startsWith("my-") ? "test" : "", "localhost:443", 3);
        if (status == -1)
            loop.exec();
        auto path = method == "CONNECT" ? "localhost:443" : "/test?q=1";
        if (status != 200 || !received.startsWith(method.toLatin1() + " " + path + " ")
            || !received.toLower().contains("x-test: value")
            || response != (method == "HEAD" || method == "CONNECT" ? "" : "ok")) {
            qWarning() << method << received << response;
            return 4;
        }
    }
    client.send("BAD METHOD", url, "", "", "", 3);
    if (status != 0)
        return 5;
    status = -1;
    client.send("GET", url, "", "", "", 3);
    client.cancel();
    return status == 0 ? 0 : 6;
}
