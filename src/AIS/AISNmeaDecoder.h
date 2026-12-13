#pragma once

#include <optional>

#include <QtCore/QByteArray>
#include <QtCore/QHash>

#include "AISVessel.h"

/// Decodes the NMEA 0183 sentences an AIS receiver outputs (!AIVDM, and !AIVDO for the own ship) into the ships they
/// describe: position reports (types 1, 2, 3 and 18), the class B extended report (19) and static data (5 and 24).
/// Sentences split over several lines are put back together first. Other message types are ignored.
class AISNmeaDecoder
{
public:
    /// The ship a sentence completes, nothing while a split message is incomplete or the sentence is not usable
    std::optional<AISVessel::Info> decodeSentence(const QByteArray& sentence);

    /// Whether the checksum after '*' matches; a sentence without one is accepted
    static bool checksumValid(const QByteArray& sentence);
    /// The ship in a whole message's armoured payload
    static std::optional<AISVessel::Info> decodePayload(const QByteArray& payload, int fillBits);

private:
    struct Fragments
    {
        int count = 0;
        QByteArray payload;
        int next = 1;
    };

    QHash<QByteArray, Fragments> _pending;  ///< split messages being assembled, by sequence id and channel
};
