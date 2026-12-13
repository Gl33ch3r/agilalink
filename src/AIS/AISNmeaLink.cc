#include "AISNmeaLink.h"

#include <QtCore/QTimer>
#include <QtNetwork/QHostAddress>
#include <QtNetwork/QNetworkDatagram>
#include <QtNetwork/QTcpSocket>
#include <QtNetwork/QUdpSocket>

#include "QGCLoggingCategory.h"

QGC_LOGGING_CATEGORY(AISNmeaLinkLog, "AIS.AISNmeaLink")

AISNmeaLink::AISNmeaLink(QObject* parent)
    : QObject(parent)
    , _reconnectTimer(new QTimer(this))
{
    _reconnectTimer->setSingleShot(true);
    _reconnectTimer->setInterval(kReconnectMs);
    (void) connect(_reconnectTimer, &QTimer::timeout, this, &AISNmeaLink::_connectTcp);
}

AISNmeaLink::~AISNmeaLink()
{
    stop();
}

QList<QByteArray> AISNmeaLink::takeLines(QByteArray& buffer)
{
    QList<QByteArray> lines;
    qsizetype end;
    while ((end = buffer.indexOf('\n')) >= 0) {
        const QByteArray line = buffer.left(end).trimmed();
        buffer.remove(0, end + 1);
        if (!line.isEmpty()) {
            lines.append(line);
        }
    }
    // Garbage without line ends must not grow without bound
    if (buffer.size() > kMaxLineLength) {
        buffer.clear();
    }
    return lines;
}

void AISNmeaLink::start(Source source, const QString& host, quint16 port)
{
    stop();
    _host = host;
    _port = port;

    if ((source == SourceUdp) && (port > 0)) {
        _udp = new QUdpSocket(this);
        (void) connect(_udp, &QUdpSocket::readyRead, this, &AISNmeaLink::_readUdp);
        if (!_udp->bind(QHostAddress::AnyIPv4, port, QAbstractSocket::ShareAddress | QAbstractSocket::ReuseAddressHint)) {
            emit errorOccurred(tr("Cannot listen for AIS on UDP port %1: %2").arg(port).arg(_udp->errorString()));
            qCWarning(AISNmeaLinkLog) << "bind failed" << port << _udp->errorString();
        } else {
            qCDebug(AISNmeaLinkLog) << "Listening for AIS on UDP port" << port;
        }
    } else if ((source == SourceTcp) && !host.isEmpty() && (port > 0)) {
        _tcp = new QTcpSocket(this);
        (void) connect(_tcp, &QTcpSocket::readyRead, this, &AISNmeaLink::_readTcp);
        (void) connect(_tcp, &QTcpSocket::disconnected, _reconnectTimer, qOverload<>(&QTimer::start));
        (void) connect(_tcp, &QTcpSocket::errorOccurred, this, [this]() {
            emit errorOccurred(tr("AIS server %1:%2: %3").arg(_host).arg(_port).arg(_tcp->errorString()));
            _reconnectTimer->start();
        });
        _connectTcp();
    }
}

void AISNmeaLink::stop()
{
    _reconnectTimer->stop();
    if (_udp) {
        _udp->disconnect(this);
        _udp->close();
        _udp->deleteLater();
        _udp = nullptr;
    }
    if (_tcp) {
        _tcp->disconnect();
        _tcp->abort();
        _tcp->deleteLater();
        _tcp = nullptr;
    }
    _buffer.clear();
}

void AISNmeaLink::_connectTcp()
{
    if (!_tcp) {
        return;
    }
    _tcp->abort();
    qCDebug(AISNmeaLinkLog) << "Connecting to the AIS server" << _host << _port;
    _tcp->connectToHost(_host, _port);
}

void AISNmeaLink::_readUdp()
{
    while (_udp && _udp->hasPendingDatagrams()) {
        QByteArray data = _udp->receiveDatagram().data();
        // A datagram may hold several sentences, and the last may lack its line end
        if (!data.endsWith('\n')) {
            data.append('\n');
        }
        for (const QByteArray& line : takeLines(data)) {
            emit sentenceReceived(line);
        }
    }
}

void AISNmeaLink::_readTcp()
{
    if (!_tcp) {
        return;
    }
    _buffer.append(_tcp->readAll());
    for (const QByteArray& line : takeLines(_buffer)) {
        emit sentenceReceived(line);
    }
}
