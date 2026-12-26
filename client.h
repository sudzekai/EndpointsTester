#pragma once
#include <QNetworkAccessManager>
#include <QElapsedTimer>
#include <QTimer>
#include <QPointer>

class Client : public QObject
{
    Q_OBJECT
public:
    Client();
    Q_INVOKABLE void send(QString method, QString address, QString headers, QString body,
                          QString target, int seconds);
    Q_INVOKABLE void cancel();
    Q_INVOKABLE void copy(QString text);
    Q_INVOKABLE QString pretty(QString text);
signals:
    void started();
    void completed(int code, QString message, QString headers, QString body,
                   qint64 milliseconds, int bytes);
private:
    QNetworkAccessManager manager;
    QPointer<QObject> active;
    QElapsedTimer elapsed;
    QTimer timer;
    void finish(int code, QString message, QString headers = {}, QByteArray data = {});
    void connectProxy(QUrl url, QString target, QByteArray fields);
};
