#include "AISNmeaDecoderTest.h"

#include "AISNmeaDecoder.h"
#include "AISNmeaLink.h"
#include "AISVesselManager.h"
#include "QmlObjectListModel.h"

void AISNmeaDecoderTest::_positionReportClassA()
{
    AISNmeaDecoder decoder;
    const std::optional<AISVessel::Info> info = decoder.decodeSentence("!AIVDM,1,1,,B,177KQJ5000G?tO`K>RA1wUbN0TKH,0*5C");
    QVERIFY(info.has_value());
    QCOMPARE(info->mmsi, 477553000u);
    QCOMPARE(info->navStatus, 5);  // moored
    QVERIFY(qAbs(info->coordinate.latitude() - 47.582833) < 1e-5);
    QVERIFY(qAbs(info->coordinate.longitude() + 122.345832) < 1e-5);
    QCOMPARE(info->speed, 0.0);
    QCOMPARE(info->course, 51.0);
    QCOMPARE(info->heading, 181.0);
}

void AISNmeaDecoderTest::_positionReportClassB()
{
    AISNmeaDecoder decoder;
    const std::optional<AISVessel::Info> info = decoder.decodeSentence("!AIVDM,1,1,,B,B52K>;h00Fc>jpUlNV@ikwpUoP06,0*4F");
    QVERIFY(info.has_value());
    QCOMPARE(info->mmsi, 338087471u);
    QVERIFY(qAbs(info->coordinate.latitude() - 40.68454) < 1e-4);
    QVERIFY(qAbs(info->coordinate.longitude() + 74.072131) < 1e-4);
    QVERIFY(qAbs(info->speed - 0.1 * 0.514444) < 1e-6);
    QCOMPARE(info->course, 79.6);
    QVERIFY(qIsNaN(info->heading));  // 511: not available
}

void AISNmeaDecoderTest::_staticDataInTwoParts()
{
    AISNmeaDecoder decoder;
    QVERIFY(!decoder.decodeSentence("!AIVDM,2,1,1,A,55?MbV02;H;s<HtKR20EHE:0@T4@Dn2222222216L961O5Gf0NSQEp6ClRp8,0*1C").has_value());
    const std::optional<AISVessel::Info> info = decoder.decodeSentence("!AIVDM,2,2,1,A,88888888880,2*25");
    QVERIFY(info.has_value());
    QCOMPARE(info->mmsi, 351759000u);
    QCOMPARE(info->callsign, QStringLiteral("3FOF8"));
    QCOMPARE(info->name, QStringLiteral("EVER DIADEM"));
    QCOMPARE(info->type, 70);
    QCOMPARE(info->length, 295.0);
    QCOMPARE(info->beam, 32.0);
    QVERIFY(!info->coordinate.isValid());
}

void AISNmeaDecoderTest::_rejected()
{
    AISNmeaDecoder decoder;
    // Bad checksum
    QVERIFY(!decoder.decodeSentence("!AIVDM,1,1,,B,177KQJ5000G?tO`K>RA1wUbN0TKH,0*5D").has_value());
    // The receiver's own ship
    QVERIFY(!decoder.decodeSentence("!AIVDO,1,1,,B,177KQJ5000G?tO`K>RA1wUbN0TKH,0*5E").has_value());
    // Not AIS
    QVERIFY(!decoder.decodeSentence("$GPGGA,123519,4807.038,N,01131.000,E,1,08,0.9,545.4,M,46.9,M,,*47").has_value());
    // A second part without its first
    QVERIFY(!decoder.decodeSentence("!AIVDM,2,2,7,A,88888888880,2*23").has_value());
    QVERIFY(AISNmeaDecoder::checksumValid("!AIVDM,1,1,,B,177KQJ5000G?tO`K>RA1wUbN0TKH,0*5C"));
}

void AISNmeaDecoderTest::_takeLines()
{
    QByteArray buffer("!AIVDM,1,1\r\n\r\n!AIVDM,2");
    QList<QByteArray> lines = AISNmeaLink::takeLines(buffer);
    QCOMPARE(lines.count(), 1);
    QCOMPARE(lines[0], QByteArray("!AIVDM,1,1"));
    QCOMPARE(buffer, QByteArray("!AIVDM,2"));

    buffer.append(",2\n");
    lines = AISNmeaLink::takeLines(buffer);
    QCOMPARE(lines.count(), 1);
    QCOMPARE(lines[0], QByteArray("!AIVDM,2,2"));
    QVERIFY(buffer.isEmpty());

    // A long run without line ends is dropped
    buffer = QByteArray(AISNmeaLink::kMaxLineLength + 10, 'x');
    QVERIFY(AISNmeaLink::takeLines(buffer).isEmpty());
    QVERIFY(buffer.isEmpty());
}

void AISNmeaDecoderTest::_staticDataReachesKnownVessel()
{
    AISVesselManager manager;
    // Static data first: kept until the ship's position arrives
    AISVessel::Info staticInfo;
    staticInfo.mmsi = 42;
    staticInfo.name = QStringLiteral("LAGUNA STAR");
    staticInfo.length = 160;
    manager.vesselUpdate(staticInfo);
    QCOMPARE(manager.vessels()->count(), 0);

    AISVessel::Info position;
    position.mmsi = 42;
    position.coordinate = QGeoCoordinate(14.4, 121.2);
    manager.vesselUpdate(position);
    QCOMPARE(manager.vessels()->count(), 1);
    AISVessel* const vessel = manager.vessels()->value<AISVessel*>(0);
    QCOMPARE(vessel->name(), QStringLiteral("LAGUNA STAR"));
    QCOMPARE(vessel->length(), 160.0);

    // Later static data updates the known ship and keeps its position
    staticInfo.callsign = QStringLiteral("DU42");
    staticInfo.coordinate = QGeoCoordinate();
    manager.vesselUpdate(staticInfo);
    QCOMPARE(vessel->callsign(), QStringLiteral("DU42"));
    QVERIFY(vessel->coordinate().isValid());
}

UT_REGISTER_TEST(AISNmeaDecoderTest, TestLabel::Unit)
