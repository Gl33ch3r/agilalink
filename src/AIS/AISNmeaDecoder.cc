#include "AISNmeaDecoder.h"

#include <QtCore/QList>
#include <QtCore/QString>

namespace {

constexpr double kKnotsToMetersPerSecond = 0.514444;

/// The bits of an AIS payload, six to each armoured character
class Bits
{
public:
    Bits(const QByteArray& payload, int fillBits)
    {
        _bits.reserve(payload.size() * 6);
        for (const char character : payload) {
            int value = static_cast<unsigned char>(character) - 48;
            if (value > 40) {
                value -= 8;
            }
            for (int bit = 5; bit >= 0; bit--) {
                _bits.append(((value >> bit) & 1) != 0);
            }
        }
        _bits.resize(qMax(qsizetype(0), _bits.size() - fillBits));
    }

    int size() const { return static_cast<int>(_bits.size()); }

    quint32 unsignedAt(int start, int length) const
    {
        quint32 value = 0;
        for (int i = start; i < start + length; i++) {
            value = (value << 1) | ((i < _bits.size()) && _bits[i] ? 1 : 0);
        }
        return value;
    }

    qint32 signedAt(int start, int length) const
    {
        const quint32 value = unsignedAt(start, length);
        const quint32 sign = 1u << (length - 1);
        return (value & sign) ? static_cast<qint32>(value) - static_cast<qint32>(1u << length) : static_cast<qint32>(value);
    }

    /// Six-bit ASCII text, without the '@' and space padding
    QString textAt(int start, int characters) const
    {
        static const char table[] = "@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_ !\"#$%&'()*+,-./0123456789:;<=>?";
        QString text;
        for (int i = 0; i < characters; i++) {
            if (start + (i + 1) * 6 > _bits.size()) {
                break;
            }
            text.append(QLatin1Char(table[unsignedAt(start + i * 6, 6)]));
        }
        while (text.endsWith(QLatin1Char('@')) || text.endsWith(QLatin1Char(' '))) {
            text.chop(1);
        }
        return text.trimmed();
    }

private:
    QList<bool> _bits;
};

QGeoCoordinate position(const Bits& bits, int lonStart, int latStart)
{
    const double longitude = bits.signedAt(lonStart, 28) / 600000.0;
    const double latitude = bits.signedAt(latStart, 27) / 600000.0;
    // 181 and 91 degrees stand for "not available"
    if ((qAbs(longitude) > 180.0) || (qAbs(latitude) > 90.0)) {
        return QGeoCoordinate();
    }
    return QGeoCoordinate(latitude, longitude);
}

void motion(AISVessel::Info& info, const Bits& bits, int sogStart, int cogStart, int headingStart)
{
    const quint32 sog = bits.unsignedAt(sogStart, 10);
    if (sog != 1023) {
        info.speed = (sog / 10.0) * kKnotsToMetersPerSecond;
    }
    const quint32 cog = bits.unsignedAt(cogStart, 12);
    if (cog < 3600) {
        info.course = cog / 10.0;
    }
    const quint32 heading = bits.unsignedAt(headingStart, 9);
    if (heading < 360) {
        info.heading = heading;
    }
}

void dimensions(AISVessel::Info& info, const Bits& bits, int start)
{
    const quint32 bow = bits.unsignedAt(start, 9);
    const quint32 stern = bits.unsignedAt(start + 9, 9);
    const quint32 port = bits.unsignedAt(start + 18, 6);
    const quint32 starboard = bits.unsignedAt(start + 24, 6);
    if ((bow + stern) > 0) {
        info.length = bow + stern;
    }
    if ((port + starboard) > 0) {
        info.beam = port + starboard;
    }
}

}  // namespace

bool AISNmeaDecoder::checksumValid(const QByteArray& sentence)
{
    const qsizetype star = sentence.lastIndexOf('*');
    if (star < 0) {
        return true;
    }
    quint8 sum = 0;
    for (qsizetype i = 1; i < star; i++) {
        sum ^= static_cast<quint8>(sentence[i]);
    }
    bool ok = false;
    const int expected = sentence.mid(star + 1, 2).toInt(&ok, 16);
    return ok && (expected == sum);
}

std::optional<AISVessel::Info> AISNmeaDecoder::decodePayload(const QByteArray& payload, int fillBits)
{
    const Bits bits(payload, fillBits);
    if (bits.size() < 38) {
        return std::nullopt;
    }

    AISVessel::Info info;
    const int type = static_cast<int>(bits.unsignedAt(0, 6));
    info.mmsi = bits.unsignedAt(8, 30);

    switch (type) {
    case 1:
    case 2:
    case 3:
        if (bits.size() < 137) {
            return std::nullopt;
        }
        info.navStatus = static_cast<int>(bits.unsignedAt(38, 4));
        motion(info, bits, 50, 116, 128);
        info.coordinate = position(bits, 61, 89);
        return info;
    case 18:
    case 19:
        if (bits.size() < 133) {
            return std::nullopt;
        }
        motion(info, bits, 46, 112, 124);
        info.coordinate = position(bits, 57, 85);
        if ((type == 19) && (bits.size() >= 301)) {
            info.name = bits.textAt(143, 20);
            info.type = static_cast<int>(bits.unsignedAt(263, 8));
            dimensions(info, bits, 271);
        }
        return info;
    case 5:
        if (bits.size() < 270) {
            return std::nullopt;
        }
        info.callsign = bits.textAt(70, 7);
        info.name = bits.textAt(112, 20);
        info.type = static_cast<int>(bits.unsignedAt(232, 8));
        dimensions(info, bits, 240);
        return info;
    case 24:
        if (bits.unsignedAt(38, 2) == 0) {
            info.name = bits.textAt(40, 20);
        } else if (bits.size() >= 162) {
            info.type = static_cast<int>(bits.unsignedAt(40, 8));
            info.callsign = bits.textAt(90, 7);
            dimensions(info, bits, 132);
        }
        return info;
    default:
        return std::nullopt;
    }
}

std::optional<AISVessel::Info> AISNmeaDecoder::decodeSentence(const QByteArray& line)
{
    const QByteArray sentence = line.trimmed();
    // !AIVDM from other ships; !AIVDO is the receiver's own ship and is not traffic
    if (!sentence.startsWith('!') || (sentence.mid(3, 3) != "VDM") || !checksumValid(sentence)) {
        return std::nullopt;
    }
    const qsizetype star = sentence.lastIndexOf('*');
    const QList<QByteArray> fields = sentence.left(star < 0 ? sentence.size() : star).split(',');
    if (fields.size() < 7) {
        return std::nullopt;
    }

    const int count = fields[1].toInt();
    const int number = fields[2].toInt();
    const QByteArray& payload = fields[5];
    const int fillBits = fields[6].toInt();
    if ((count < 1) || (number < 1) || (number > count)) {
        return std::nullopt;
    }
    if (count == 1) {
        return decodePayload(payload, fillBits);
    }

    // Parts of one message share a sequence id; the channel keeps two receivers' parts apart
    const QByteArray key = fields[3] + ',' + fields[4];
    Fragments& fragments = _pending[key];
    if (number == 1) {
        fragments = Fragments{count, payload, 2};
        return std::nullopt;
    }
    if ((fragments.count != count) || (fragments.next != number)) {
        _pending.remove(key);
        return std::nullopt;
    }
    fragments.payload += payload;
    fragments.next++;
    if (number < count) {
        return std::nullopt;
    }
    const QByteArray whole = fragments.payload;
    _pending.remove(key);
    return decodePayload(whole, fillBits);
}
