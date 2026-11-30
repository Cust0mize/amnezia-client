#include <QElapsedTimer>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSignalSpy>
#include <QTcpSocket>
#include <QTest>

#include "core/controllers/lanConfigReceiver.h"

namespace
{
    QByteArray sendRawHttp(quint16 port, const QByteArray &request)
    {
        QTcpSocket socket;
        socket.connectToHost(QHostAddress::LocalHost, port);
        if (!socket.waitForConnected(2000)) {
            return {};
        }

        socket.write(request);
        socket.flush();

        QByteArray response;
        QElapsedTimer timer;
        timer.start();
        while (timer.elapsed() < 3000) {
            QCoreApplication::processEvents(QEventLoop::AllEvents, 20);
            if (socket.waitForReadyRead(50)) {
                response.append(socket.readAll());
            } else if (socket.state() == QAbstractSocket::UnconnectedState) {
                response.append(socket.readAll());
                break;
            }
        }
        return response;
    }

    QByteArray makePostImport(const QJsonObject &payload)
    {
        const QByteArray body = QJsonDocument(payload).toJson(QJsonDocument::Compact);
        QByteArray req;
        req.append("POST /import HTTP/1.1\r\n");
        req.append("Host: 127.0.0.1\r\n");
        req.append("Content-Type: application/json\r\n");
        req.append("Content-Length: " + QByteArray::number(body.size()) + "\r\n");
        req.append("Connection: close\r\n\r\n");
        req.append(body);
        return req;
    }
}

class TestLanConfigReceiver : public QObject
{
    Q_OBJECT

private slots:
    void startAndStop()
    {
        LanConfigReceiver receiver;
        QVERIFY(!receiver.isRunning());

        QVERIFY(receiver.start(QHostAddress::LocalHost, 0));
        QVERIFY(receiver.isRunning());
        QVERIFY(receiver.port() > 0);
        QCOMPARE(receiver.hostAddress(), QStringLiteral("127.0.0.1"));
        QCOMPARE(receiver.token().size(), 32);
        QCOMPARE(receiver.pin().size(), 4);
        QVERIFY(receiver.url().contains(receiver.token()));
        QCOMPARE(receiver.shortUrl(), QStringLiteral("http://127.0.0.1:%1").arg(receiver.port()));

        receiver.stop();
        QVERIFY(!receiver.isRunning());
        QVERIFY(receiver.url().isEmpty());
    }

    void getUploadPage()
    {
        LanConfigReceiver receiver;
        QVERIFY(receiver.start(QHostAddress::LocalHost, 0));

        const QByteArray req = "GET /?t=" + receiver.token().toUtf8()
                + " HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n";
        const QByteArray resp = sendRawHttp(receiver.port(), req);

        QVERIFY(resp.startsWith("HTTP/1.1 200 OK"));
        QVERIFY(resp.contains("text/html"));
        QVERIFY(resp.contains("AmneziaVPN TV"));
    }

    void postImportWithToken()
    {
        LanConfigReceiver receiver;
        QVERIFY(receiver.start(QHostAddress::LocalHost, 0));

        QSignalSpy receivedSpy(&receiver, &LanConfigReceiver::configReceived);

        QJsonObject payload;
        payload.insert(QStringLiteral("token"), receiver.token());
        payload.insert(QStringLiteral("data"), QStringLiteral("vpn://test-key-payload"));
        payload.insert(QStringLiteral("fileName"), QStringLiteral("test.vpn"));

        const QByteArray resp = sendRawHttp(receiver.port(), makePostImport(payload));
        QVERIFY(resp.startsWith("HTTP/1.1 200 OK"));
        QCOMPARE(receivedSpy.count(), 1);
        QCOMPARE(receivedSpy.at(0).at(0).toString(), QStringLiteral("vpn://test-key-payload"));
        QCOMPARE(receivedSpy.at(0).at(1).toString(), QStringLiteral("test.vpn"));
        QVERIFY(!receiver.isRunning());
    }

    void postImportWithPin()
    {
        LanConfigReceiver receiver;
        QVERIFY(receiver.start(QHostAddress::LocalHost, 0));

        QSignalSpy receivedSpy(&receiver, &LanConfigReceiver::configReceived);

        QJsonObject payload;
        payload.insert(QStringLiteral("pin"), receiver.pin());
        payload.insert(QStringLiteral("data"), QStringLiteral("vless://example"));

        const QByteArray resp = sendRawHttp(receiver.port(), makePostImport(payload));
        QVERIFY(resp.startsWith("HTTP/1.1 200 OK"));
        QCOMPARE(receivedSpy.count(), 1);
        QCOMPARE(receivedSpy.at(0).at(0).toString(), QStringLiteral("vless://example"));
        QVERIFY(!receiver.isRunning());
    }

    void rejectInvalidCredentials()
    {
        LanConfigReceiver receiver;
        QVERIFY(receiver.start(QHostAddress::LocalHost, 0));

        QSignalSpy receivedSpy(&receiver, &LanConfigReceiver::configReceived);

        QJsonObject payload;
        payload.insert(QStringLiteral("token"), QStringLiteral("wrong"));
        payload.insert(QStringLiteral("pin"), QStringLiteral("99999"));
        payload.insert(QStringLiteral("data"), QStringLiteral("vpn://unauthorized"));

        const QByteArray resp = sendRawHttp(receiver.port(), makePostImport(payload));
        QVERIFY(resp.startsWith("HTTP/1.1 403 Forbidden"));
        QCOMPARE(receivedSpy.count(), 0);
        QVERIFY(receiver.isRunning());
    }

    void rejectEmptyPayload()
    {
        LanConfigReceiver receiver;
        QVERIFY(receiver.start(QHostAddress::LocalHost, 0));

        QJsonObject payload;
        payload.insert(QStringLiteral("token"), receiver.token());
        payload.insert(QStringLiteral("data"), QStringLiteral("   "));

        const QByteArray resp = sendRawHttp(receiver.port(), makePostImport(payload));
        QVERIFY(resp.startsWith("HTTP/1.1 400 Bad Request"));
        QVERIFY(receiver.isRunning());
    }

    void timeoutStopsServer()
    {
        LanConfigReceiver receiver;
        receiver.setTimeoutMs(80);
        QSignalSpy timeoutSpy(&receiver, &LanConfigReceiver::timedOut);

        QVERIFY(receiver.start(QHostAddress::LocalHost, 0));
        QVERIFY(timeoutSpy.wait(1000));
        QVERIFY(!receiver.isRunning());
    }
};

QTEST_MAIN(TestLanConfigReceiver)
#include "testLanConfigReceiver.moc"
