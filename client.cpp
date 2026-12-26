#include "client.h"
#include <QClipboard>
#include <QGuiApplication>
#include <QNetworkReply>
#include <QJsonDocument>
#include <QRegularExpression>
#include <QSslSocket>

Client::Client()
{
    timer.setSingleShot(true);
    connect(&timer, &QTimer::timeout, this, [this] {
        finish(0, "Истекло время ожидания");
    });
}

void Client::copy(QString text)
{
    QGuiApplication::clipboard()->setText(text);
}

QString Client::pretty(QString text)
{
    auto doc = QJsonDocument::fromJson(text.toUtf8());
    return doc.isNull() ? text : QString::fromUtf8(doc.toJson()).trimmed();
}

void Client::cancel()
{
    if (active)
        finish(0, "Запрос отменён");
}

void Client::finish(int code, QString message, QString headers, QByteArray data)
{
    timer.stop();
    if (auto *job = active.data()) {
        active.clear();
        job->disconnect(this);
        if (auto *reply = qobject_cast<QNetworkReply *>(job); reply && !reply->isFinished())
            reply->abort();
        job->deleteLater();
    }
    emit completed(code, message, headers, QString::fromUtf8(data), elapsed.elapsed(), data.size());
}

void Client::send(QString method, QString address, QString headers, QString body,
                  QString target, int seconds)
{
    if (active)
        return;
    elapsed.start();
    static const QRegularExpression token(R"(\A[!#$%&'*+.^_|~0-9A-Za-z`-]+\z)");
    if (!token.match(method).hasMatch() || method == "*" || method == "PRI")
        return finish(0, "Укажите допустимый метод HTTP. PRI и * зарезервированы.");

    QUrl url(address.trimmed());
    if (!url.isValid() || url.host().isEmpty() || !url.userInfo().isEmpty()
        || (url.scheme() != "http" && url.scheme() != "https"))
        return finish(0, "Введите URL с http:// или https:// без логина и пароля");

    if (!body.isEmpty() && (method == "TRACE" || method == "CONNECT" || method == "HEAD"))
        return finish(0, "Очистите тело запроса для " + method);

    QNetworkRequest request(url);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
    request.setAttribute(QNetworkRequest::CookieLoadControlAttribute, QNetworkRequest::Manual);
    request.setAttribute(QNetworkRequest::CookieSaveControlAttribute, QNetworkRequest::Manual);
    request.setAttribute(QNetworkRequest::AuthenticationReuseAttribute, QNetworkRequest::Manual);
    QByteArray fields;
    for (const auto &line : headers.split('\n')) {
        if (line.trimmed().isEmpty())
            continue;
        int pos = line.indexOf(':');
        auto key = line.left(pos).trimmed();
        auto value = line.mid(pos + 1).trimmed().toUtf8();
        static const QRegularExpression invalid(R"([\x00-\x08\x0A-\x1F\x7F])");
        if (pos < 1 || !token.match(key).hasMatch() || invalid.match(line).hasMatch())
            return finish(0, "Формат заголовка — Имя: значение");
        auto name = key.toLower().toLatin1();
        if (name == "content-length" || name == "transfer-encoding" || name == "host")
            return finish(0, key + " задаётся автоматически");
        if (request.hasRawHeader(name))
            return finish(0, "Повторяется заголовок " + key);
        if (method == "TRACE" && (name == "cookie" || name == "authorization"
                                  || name == "proxy-authorization"))
            return finish(0, "Удалите учётные данные из TRACE");
        request.setRawHeader(name, value);
        fields += key.toLatin1() + ": " + value + "\r\n";
    }

    timer.start(qBound(1, seconds, 300) * 1000);
    if (method == "CONNECT")
        return connectProxy(url, target, fields);

    if (!body.isEmpty() && !request.hasRawHeader("content-type"))
        request.setRawHeader("Content-Type", "application/json");

    auto *reply = method == "HEAD" ? manager.head(request)
        : manager.sendCustomRequest(request, method.toLatin1(), body.toUtf8());
    active = reply;
    connect(reply, &QNetworkReply::finished, this, [this, reply] {
        int code = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        QStringList lines;
        for (auto pair : reply->rawHeaderPairs())
            lines << QString::fromLatin1(pair.first + ": " + pair.second);
        auto reason = reply->attribute(QNetworkRequest::HttpReasonPhraseAttribute).toString();
        if (!code || (reply->error() && code < 400))
            return finish(0, reply->errorString(), lines.join('\n'));
        finish(code, reason, lines.join('\n'), reply->readAll());
    });
    emit started();
}

// CONNECT uses authority-form. Stop after the proxy handshake, before tunnel traffic.
void Client::connectProxy(QUrl url, QString target, QByteArray fields)
{
    QUrl destination("http://" + target, QUrl::StrictMode);
    if (!destination.isValid() || destination.host().isEmpty() || destination.port() < 1
        || target.contains('@') || !destination.path().isEmpty()
        || destination.hasQuery() || destination.hasFragment())
        return finish(0, "Укажите цель CONNECT в формате host:port");

    auto *socket = new QSslSocket(this);
    active = socket;
    auto authority = destination.authority(QUrl::FullyEncoded).toLatin1();
    bool tls = url.scheme() == "https";
    connect(socket, tls ? &QSslSocket::encrypted : &QSslSocket::connected, this,
            [socket, authority, fields] {
        socket->write("CONNECT " + authority + " HTTP/1.1\r\nHost: " + authority
                      + "\r\n" + fields + "\r\n");
    });
    connect(socket, &QSslSocket::errorOccurred, this, [this, socket] {
        finish(0, socket->errorString());
    });
    connect(socket, &QSslSocket::readyRead, this, [this, socket] {
        auto buffer = socket->peek(65536);
        int end = buffer.indexOf("\r\n\r\n");
        if (end < 0) {
            if (buffer.size() == 65536)
                finish(0, "Слишком длинные заголовки прокси");
            return;
        }
        auto lines = QString::fromLatin1(buffer.left(end)).split("\r\n");
        auto status = lines.takeFirst();
        int code = status.section(' ', 1, 1).toInt();
        finish(code, code ? status.section(' ', 2) : "Некорректный ответ прокси", lines.join('\n'));
    });
    if (tls)
        socket->connectToHostEncrypted(url.host(), url.port(443));
    else
        socket->connectToHost(url.host(), url.port(80));
    emit started();
}
