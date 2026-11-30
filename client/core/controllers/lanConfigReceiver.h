#ifndef LANCONFIGRECEIVER_H
#define LANCONFIGRECEIVER_H

#include <QByteArray>
#include <QHash>
#include <QHostAddress>
#include <QObject>
#include <QString>
#include <QTcpServer>
#include <QTimer>

class QTcpSocket;

class LanConfigReceiver : public QObject
{
    Q_OBJECT

public:
    explicit LanConfigReceiver(QObject *parent = nullptr);
    ~LanConfigReceiver() override;

    bool start(const QHostAddress &bindAddress = QHostAddress::AnyIPv4, quint16 port = 0);
    void stop();

    bool isRunning() const;
    QString url() const;
    QString shortUrl() const;
    QString pin() const;
    QString token() const;
    quint16 port() const;
    QString hostAddress() const;

    void setTimeoutMs(int timeoutMs);

    static QString detectLanIpAddress();

signals:
    void runningChanged();
    void configReceived(const QString &data, const QString &fileName);
    void errorOccurred(const QString &message);
    void timedOut();

private slots:
    void onNewConnection();
    void onSocketReadyRead();
    void onSocketDisconnected();
    void onTimeout();

private:
    static constexpr qsizetype kMaxHeaderBytes = 16 * 1024;
    static constexpr qsizetype kMaxPayloadBytes = 2 * 1024 * 1024;
    static constexpr int kDefaultTimeoutMs = 5 * 60 * 1000;

    void processRequest(QTcpSocket *socket, const QByteArray &rawRequest);
    void handleGetPage(QTcpSocket *socket, const QString &target);
    void handlePostImport(QTcpSocket *socket, const QByteArray &body);
    void sendHttpResponse(QTcpSocket *socket, int statusCode, const QByteArray &statusText,
                          const QByteArray &contentType, const QByteArray &body);
    void sendJsonResponse(QTcpSocket *socket, int statusCode, const QByteArray &statusText,
                          bool ok, const QString &error = {});
    QByteArray buildUploadPageHtml(bool hasTokenInQuery) const;
    void closeAllSockets();
    void generateCredentials();

    QTcpServer *m_server = nullptr;
    QTimer m_timeoutTimer;
    QHash<QTcpSocket *, QByteArray> m_buffers;

    QString m_hostAddress;
    QString m_token;
    QString m_pin;
    quint16 m_port = 0;
    int m_timeoutMs = kDefaultTimeoutMs;
};

#endif
