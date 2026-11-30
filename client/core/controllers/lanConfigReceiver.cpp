#include "lanConfigReceiver.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkInterface>
#include <QRandomGenerator>
#include <QStringList>
#include <QTcpSocket>
#include <QUrl>
#include <QUrlQuery>

namespace
{
    bool isIgnoredInterfaceName(const QString &name)
    {
        const QString lower = name.toLower();
        static const QStringList ignoredPrefixes = {
            QStringLiteral("lo"),
            QStringLiteral("tun"),
            QStringLiteral("tap"),
            QStringLiteral("wg"),
            QStringLiteral("awg"),
            QStringLiteral("utun"),
            QStringLiteral("ppp"),
            QStringLiteral("docker"),
            QStringLiteral("veth"),
            QStringLiteral("br-"),
            QStringLiteral("tailscale"),
            QStringLiteral("firezone"),
            QStringLiteral("vethernet"),
            QStringLiteral("wsl"),
            QStringLiteral("rmnet"),
            QStringLiteral("ccmni")
        };

        for (const QString &prefix : ignoredPrefixes) {
            if (lower.startsWith(prefix) || lower.contains(QStringLiteral("vpn"))) {
                return true;
            }
        }
        return false;
    }

    bool isPrivateLanIpv4(const QHostAddress &address)
    {
        if (address.protocol() != QAbstractSocket::IPv4Protocol) {
            return false;
        }
        const quint32 ip = address.toIPv4Address();
        const bool is10 = (ip & 0xFF000000u) == 0x0A000000u;
        const bool is172 = (ip & 0xFFF00000u) == 0xAC100000u;
        const bool is192 = (ip & 0xFFFF0000u) == 0xC0A80000u;
        return is10 || is172 || is192;
    }

    int interfacePriority(const QNetworkInterface &iface)
    {
        switch (iface.type()) {
        case QNetworkInterface::Wifi:
        case QNetworkInterface::Ethernet:
            return 2;
        default:
            return 1;
        }
    }

    qsizetype parseContentLength(const QByteArray &headerBlock)
    {
        const QList<QByteArray> lines = headerBlock.split('\n');
        for (const QByteArray &rawLine : lines) {
            const QByteArray line = rawLine.trimmed();
            const qsizetype colon = line.indexOf(':');
            if (colon <= 0) {
                continue;
            }
            if (line.left(colon).trimmed().compare("content-length", Qt::CaseInsensitive) == 0) {
                bool ok = false;
                const qsizetype value = line.mid(colon + 1).trimmed().toLongLong(&ok);
                return ok && value >= 0 ? value : -1;
            }
        }
        return 0;
    }
}

LanConfigReceiver::LanConfigReceiver(QObject *parent)
    : QObject(parent)
{
    m_timeoutTimer.setSingleShot(true);
    connect(&m_timeoutTimer, &QTimer::timeout, this, &LanConfigReceiver::onTimeout);
}

LanConfigReceiver::~LanConfigReceiver()
{
    stop();
}

bool LanConfigReceiver::start(const QHostAddress &bindAddress, quint16 port)
{
    stop();

    const QString host = (bindAddress == QHostAddress::LocalHost)
            ? QStringLiteral("127.0.0.1")
            : detectLanIpAddress();

    if (host.isEmpty()) {
        emit errorOccurred(tr("No active local network connection found"));
        return false;
    }

    m_server = new QTcpServer(this);
    connect(m_server, &QTcpServer::newConnection, this, &LanConfigReceiver::onNewConnection);

    if (!m_server->listen(bindAddress, port)) {
        const QString err = m_server->errorString();
        delete m_server;
        m_server = nullptr;
        emit errorOccurred(tr("Failed to start local receiver: %1").arg(err));
        return false;
    }

    m_hostAddress = host;
    m_port = m_server->serverPort();
    generateCredentials();
    m_timeoutTimer.start(m_timeoutMs);

    emit runningChanged();
    return true;
}

void LanConfigReceiver::stop()
{
    const bool wasRunning = isRunning();

    m_timeoutTimer.stop();
    closeAllSockets();

    if (m_server) {
        m_server->close();
        m_server->disconnect(this);
        m_server->deleteLater();
        m_server = nullptr;
    }

    m_hostAddress.clear();
    m_token.clear();
    m_pin.clear();
    m_port = 0;

    if (wasRunning) {
        emit runningChanged();
    }
}

bool LanConfigReceiver::isRunning() const
{
    return m_server != nullptr && m_server->isListening();
}

QString LanConfigReceiver::url() const
{
    if (!isRunning()) {
        return {};
    }
    return QStringLiteral("http://%1:%2/?t=%3").arg(m_hostAddress).arg(m_port).arg(m_token);
}

QString LanConfigReceiver::shortUrl() const
{
    if (!isRunning()) {
        return {};
    }
    return QStringLiteral("http://%1:%2").arg(m_hostAddress).arg(m_port);
}

QString LanConfigReceiver::pin() const
{
    return m_pin;
}

QString LanConfigReceiver::token() const
{
    return m_token;
}

quint16 LanConfigReceiver::port() const
{
    return m_port;
}

QString LanConfigReceiver::hostAddress() const
{
    return m_hostAddress;
}

void LanConfigReceiver::setTimeoutMs(int timeoutMs)
{
    m_timeoutMs = timeoutMs;
    if (m_timeoutTimer.isActive()) {
        m_timeoutTimer.start(m_timeoutMs);
    }
}

QString LanConfigReceiver::detectLanIpAddress()
{
    QString bestPrivateIp;
    int bestPrivatePriority = -1;
    QString fallbackIp;

    const QList<QNetworkInterface> interfaces = QNetworkInterface::allInterfaces();
    for (const QNetworkInterface &iface : interfaces) {
        const auto flags = iface.flags();
        if (!flags.testFlag(QNetworkInterface::IsUp)
            || !flags.testFlag(QNetworkInterface::IsRunning)
            || flags.testFlag(QNetworkInterface::IsLoopBack)
            || flags.testFlag(QNetworkInterface::IsPointToPoint)) {
            continue;
        }

        if (isIgnoredInterfaceName(iface.name()) || isIgnoredInterfaceName(iface.humanReadableName())) {
            continue;
        }

        const int priority = interfacePriority(iface);
        const QList<QNetworkAddressEntry> entries = iface.addressEntries();
        for (const QNetworkAddressEntry &entry : entries) {
            const QHostAddress ip = entry.ip();
            if (ip.protocol() != QAbstractSocket::IPv4Protocol || ip.isLoopback() || ip.isLinkLocal()) {
                continue;
            }

            if (isPrivateLanIpv4(ip)) {
                if (priority > bestPrivatePriority) {
                    bestPrivatePriority = priority;
                    bestPrivateIp = ip.toString();
                }
            } else if (fallbackIp.isEmpty()) {
                fallbackIp = ip.toString();
            }
        }
    }

    return !bestPrivateIp.isEmpty() ? bestPrivateIp : fallbackIp;
}

void LanConfigReceiver::onNewConnection()
{
    while (m_server && m_server->hasPendingConnections()) {
        QTcpSocket *socket = m_server->nextPendingConnection();
        socket->setParent(this);
        m_buffers.insert(socket, QByteArray());
        connect(socket, &QTcpSocket::readyRead, this, &LanConfigReceiver::onSocketReadyRead);
        connect(socket, &QTcpSocket::disconnected, this, &LanConfigReceiver::onSocketDisconnected);
    }
}

void LanConfigReceiver::onSocketReadyRead()
{
    auto *socket = qobject_cast<QTcpSocket *>(sender());
    if (!socket || !m_buffers.contains(socket)) {
        return;
    }

    QByteArray &buffer = m_buffers[socket];
    buffer.append(socket->readAll());

    const qsizetype headerEnd = buffer.indexOf("\r\n\r\n");
    if (headerEnd < 0) {
        if (buffer.size() > kMaxHeaderBytes) {
            sendJsonResponse(socket, 413, "Payload Too Large", false, tr("Request headers too large"));
        }
        return;
    }

    if (headerEnd > kMaxHeaderBytes) {
        sendJsonResponse(socket, 413, "Payload Too Large", false, tr("Request headers too large"));
        return;
    }

    const qsizetype contentLength = parseContentLength(buffer.left(headerEnd));
    if (contentLength < 0 || contentLength > kMaxPayloadBytes) {
        sendJsonResponse(socket, 413, "Payload Too Large", false, tr("Config size exceeds limit"));
        return;
    }

    const qsizetype totalExpected = headerEnd + 4 + contentLength;
    if (buffer.size() < totalExpected) {
        return;
    }

    const QByteArray request = buffer.left(totalExpected);
    m_buffers.remove(socket);
    processRequest(socket, request);
}

void LanConfigReceiver::onSocketDisconnected()
{
    auto *socket = qobject_cast<QTcpSocket *>(sender());
    if (!socket) {
        return;
    }
    m_buffers.remove(socket);
    socket->deleteLater();
}

void LanConfigReceiver::onTimeout()
{
    stop();
    emit timedOut();
}

void LanConfigReceiver::processRequest(QTcpSocket *socket, const QByteArray &rawRequest)
{
    const qsizetype headerEnd = rawRequest.indexOf("\r\n\r\n");
    if (headerEnd < 0) {
        sendJsonResponse(socket, 400, "Bad Request", false, tr("Malformed request"));
        return;
    }

    const qsizetype firstLineEnd = rawRequest.indexOf("\r\n");
    const QByteArray requestLine = (firstLineEnd > 0) ? rawRequest.left(firstLineEnd) : rawRequest.left(headerEnd);
    const QList<QByteArray> parts = requestLine.split(' ');
    if (parts.size() < 2) {
        sendJsonResponse(socket, 400, "Bad Request", false, tr("Malformed request"));
        return;
    }

    const QByteArray method = parts.at(0);
    const QString target = QString::fromUtf8(parts.at(1));
    const QUrl parsedUrl(target);
    const QString path = parsedUrl.path();
    const QByteArray body = rawRequest.mid(headerEnd + 4);

    if (method == "GET" && (path == QStringLiteral("/") || path.isEmpty())) {
        handleGetPage(socket, target);
        return;
    }

    if (method == "POST" && path == QStringLiteral("/import")) {
        handlePostImport(socket, body);
        return;
    }

    sendJsonResponse(socket, 404, "Not Found", false, tr("Not found"));
}

void LanConfigReceiver::handleGetPage(QTcpSocket *socket, const QString &target)
{
    const QUrlQuery query(QUrl(target).query());
    const bool hasValidToken = !m_token.isEmpty() && query.queryItemValue(QStringLiteral("t")) == m_token;
    const QByteArray html = buildUploadPageHtml(hasValidToken);
    sendHttpResponse(socket, 200, "OK", "text/html; charset=utf-8", html);
}

void LanConfigReceiver::handlePostImport(QTcpSocket *socket, const QByteArray &body)
{
    QJsonParseError parseError;
    const QJsonDocument doc = QJsonDocument::fromJson(body, &parseError);
    if (parseError.error != QJsonParseError::NoError || !doc.isObject()) {
        sendJsonResponse(socket, 400, "Bad Request", false, tr("Invalid JSON payload"));
        return;
    }

    const QJsonObject obj = doc.object();
    const QString providedToken = obj.value(QStringLiteral("token")).toString();
    const QString providedPin = obj.value(QStringLiteral("pin")).toString().trimmed();

    const bool tokenMatches = !m_token.isEmpty() && providedToken == m_token;
    const bool pinMatches = !m_pin.isEmpty() && providedPin == m_pin;
    if (!tokenMatches && !pinMatches) {
        sendJsonResponse(socket, 403, "Forbidden", false, tr("Invalid PIN or session token"));
        return;
    }

    const QString data = obj.value(QStringLiteral("data")).toString().trimmed();
    const QString fileName = obj.value(QStringLiteral("fileName")).toString().trimmed();
    if (data.isEmpty()) {
        sendJsonResponse(socket, 400, "Bad Request", false, tr("Config data is empty"));
        return;
    }

    sendJsonResponse(socket, 200, "OK", true);
    socket->flush();

    QMetaObject::invokeMethod(this, [this, data, fileName]() {
        stop();
        emit configReceived(data, fileName);
    }, Qt::QueuedConnection);
}

void LanConfigReceiver::sendHttpResponse(QTcpSocket *socket, int statusCode, const QByteArray &statusText,
                                         const QByteArray &contentType, const QByteArray &body)
{
    QByteArray response;
    response.append("HTTP/1.1 ");
    response.append(QByteArray::number(statusCode));
    response.append(' ');
    response.append(statusText);
    response.append("\r\nContent-Type: ");
    response.append(contentType);
    response.append("\r\nContent-Length: ");
    response.append(QByteArray::number(body.size()));
    response.append("\r\nCache-Control: no-store");
    response.append("\r\nConnection: close\r\n\r\n");
    response.append(body);

    socket->write(response);
    socket->disconnectFromHost();
}

void LanConfigReceiver::sendJsonResponse(QTcpSocket *socket, int statusCode, const QByteArray &statusText,
                                         bool ok, const QString &error)
{
    QJsonObject obj;
    obj.insert(QStringLiteral("ok"), ok);
    if (!error.isEmpty()) {
        obj.insert(QStringLiteral("error"), error);
    }
    sendHttpResponse(socket, statusCode, statusText, "application/json; charset=utf-8",
                     QJsonDocument(obj).toJson(QJsonDocument::Compact));
}

QByteArray LanConfigReceiver::buildUploadPageHtml(bool hasTokenInQuery) const
{
    const QString pinBlockClass = hasTokenInQuery ? QStringLiteral("hidden") : QString();
    const QString html = QStringLiteral(R"HTML(<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>AmneziaVPN TV</title>
<style>
*{box-sizing:border-box}
body{margin:0;padding:20px;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;background:#101012;color:#fafafa;display:flex;justify-content:center}
.card{width:100%;max-width:520px;background:#18181b;border:1px solid #313136;border-radius:16px;padding:24px}
h1{margin:0 0 8px;font-size:22px}
p{margin:0 0 18px;color:#a1a1aa;font-size:14px;line-height:1.45}
label{display:block;margin:14px 0 6px;font-size:13px;color:#e4e4e7}
input[type=text],textarea{width:100%;background:#1f1f23;color:#fafafa;border:1px solid #52525b;border-radius:10px;padding:12px;font-size:15px}
textarea{min-height:130px;resize:vertical;font-family:monospace}
.file-row{margin-top:14px}
input[type=file]{width:100%;color:#a1a1aa}
button{width:100%;margin-top:18px;padding:14px;border:0;border-radius:12px;background:#e4e4e7;color:#09090b;font-size:16px;font-weight:600;cursor:pointer}
button:disabled{opacity:.5;cursor:default}
.status{margin-top:14px;padding:12px;border-radius:10px;font-size:14px;display:none}
.status.ok{display:block;background:#14532d;color:#bbf7d0}
.status.err{display:block;background:#7f1d1d;color:#fecaca}
.hidden{display:none}
</style>
</head>
<body>
<div class="card">
<h1>AmneziaVPN TV</h1>
<p>Paste a vpn:// key, link, or select a config file (.conf, .ovpn, .json, .backup) to send it to your TV.</p>
<div class="%1" id="pinWrap">
<label for="pin">4-digit PIN shown on TV</label>
<input id="pin" type="text" inputmode="numeric" maxlength="4" placeholder="0000">
</div>
<label for="keyInput">Key or config text</label>
<textarea id="keyInput" placeholder="vpn://..."></textarea>
<div class="file-row">
<label for="fileInput">Or choose a config file</label>
<input id="fileInput" type="file" accept=".conf,.ovpn,.json,.backup,.txt,.vpn">
</div>
<button id="sendBtn" type="button">Send to TV</button>
<div id="status" class="status"></div>
</div>
<script>
const params = new URLSearchParams(window.location.search);
const token = params.get("t") || "";
const keyInput = document.getElementById("keyInput");
const fileInput = document.getElementById("fileInput");
const pinInput = document.getElementById("pin");
const sendBtn = document.getElementById("sendBtn");
const statusEl = document.getElementById("status");
let selectedFileName = "";
fileInput.addEventListener("change", () => {
  const f = fileInput.files && fileInput.files[0];
  if (!f) { selectedFileName = ""; return; }
  selectedFileName = f.name || "";
  const reader = new FileReader();
  reader.onload = () => { keyInput.value = String(reader.result || ""); };
  reader.readAsText(f);
});
function showStatus(msg, ok) {
  statusEl.textContent = msg;
  statusEl.className = "status " + (ok ? "ok" : "err");
}
sendBtn.addEventListener("click", async () => {
  const data = keyInput.value.trim();
  if (!data) { showStatus("Paste a key or select a file first.", false); return; }
  sendBtn.disabled = true;
  try {
    const res = await fetch("/import", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ token, pin: pinInput ? pinInput.value.trim() : "", data, fileName: selectedFileName })
    });
    const json = await res.json();
    if (res.ok && json.ok) {
      showStatus("Sent! Continue on your TV.", true);
    } else {
      showStatus(json.error || "Failed to send config.", false);
      sendBtn.disabled = false;
    }
  } catch (e) {
    showStatus("Connection error. Check that phone and TV are on the same Wi-Fi.", false);
    sendBtn.disabled = false;
  }
});
</script>
</body>
</html>
)HTML").arg(pinBlockClass);

    return html.toUtf8();
}

void LanConfigReceiver::closeAllSockets()
{
    const QList<QTcpSocket *> sockets = m_buffers.keys();
    m_buffers.clear();
    for (QTcpSocket *socket : sockets) {
        socket->disconnect(this);
        socket->abort();
        socket->deleteLater();
    }
}

void LanConfigReceiver::generateCredentials()
{
    QByteArray rawToken(16, Qt::Uninitialized);
    QRandomGenerator::system()->fillRange(reinterpret_cast<quint32 *>(rawToken.data()), rawToken.size() / 4);
    m_token = QString::fromLatin1(rawToken.toHex());

    const quint32 pinValue = QRandomGenerator::system()->bounded(10000u);
    m_pin = QStringLiteral("%1").arg(pinValue, 4, 10, QLatin1Char('0'));
}
