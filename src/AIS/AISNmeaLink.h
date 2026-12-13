#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QList>
#include <QtCore/QObject>
#include <QtCore/QString>

class QTcpSocket;
class QTimer;
class QUdpSocket;

/// The NMEA sentences an AIS receiver on the companion computer sends over the network: received as UDP datagrams on
/// a port, or read from a TCP server the companion runs. Each complete line is passed on as a sentence. A TCP
/// connection that drops is tried again every kReconnectMs.
class AISNmeaLink : public QObject
{
    Q_OBJECT

public:
    enum Source {
        SourceOff,
        SourceUdp,  ///< listen on port
        SourceTcp,  ///< connect to host:port
    };

    explicit AISNmeaLink(QObject* parent = nullptr);
    ~AISNmeaLink() override;

    static constexpr int kReconnectMs = 5000;
    static constexpr qsizetype kMaxLineLength = 1024;

    void start(Source source, const QString& host, quint16 port);
    void stop();

    /// Splits the received bytes into lines, keeping an unfinished one for the next bytes
    static QList<QByteArray> takeLines(QByteArray& buffer);

signals:
    void sentenceReceived(const QByteArray& sentence);
    void errorOccurred(const QString& error);

private:
    void _connectTcp();
    void _readUdp();
    void _readTcp();

    QUdpSocket* _udp = nullptr;
    QTcpSocket* _tcp = nullptr;
    QTimer* _reconnectTimer = nullptr;
    QString _host;
    quint16 _port = 0;
    QByteArray _buffer;
};
