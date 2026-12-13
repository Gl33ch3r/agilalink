#include "AISVesselManagerTest.h"

#include "AISVesselManager.h"
#include "MAVLinkLib.h"

namespace {

const QGeoCoordinate kHome(14.4000, 121.2000);

mavlink_message_t aisMessage(uint32_t mmsi, const QGeoCoordinate& coordinate, uint16_t flags, const char* name = "",
                             const char* callsign = "")
{
    QByteArray nameBytes(name);
    nameBytes.resize(MAVLINK_MSG_AIS_VESSEL_FIELD_NAME_LEN);
    QByteArray callsignBytes(callsign);
    callsignBytes.resize(MAVLINK_MSG_AIS_VESSEL_FIELD_CALLSIGN_LEN);

    mavlink_message_t message{};
    (void) mavlink_msg_ais_vessel_pack_chan(1, 1, MAVLINK_COMM_0, &message, mmsi,
                                            coordinate.isValid() ? static_cast<int32_t>(coordinate.latitude() * 1e7) : INT32_MAX,
                                            coordinate.isValid() ? static_cast<int32_t>(coordinate.longitude() * 1e7) : INT32_MAX,
                                            9050, 9100, 520, 0, 7, 30, 100, 20, 8, 7, callsignBytes.constData(),
                                            nameBytes.constData(), 2, flags);
    return message;
}

}  // namespace

void AISVesselManagerTest::_decode()
{
    const uint16_t flags = AIS_FLAGS_VALID_COG | AIS_FLAGS_VALID_VELOCITY | AIS_FLAGS_VALID_DIMENSIONS
                           | AIS_FLAGS_VALID_NAME | AIS_FLAGS_VALID_CALLSIGN;
    const AISVessel::Info info = AISVesselManager::decode(aisMessage(548771200, kHome, flags, "BANCA RAPIDO@@@", "DU77 "));
    QCOMPARE(info.mmsi, 548771200u);
    QVERIFY(qAbs(info.coordinate.latitude() - kHome.latitude()) < 1e-6);
    QVERIFY(qAbs(info.coordinate.longitude() - kHome.longitude()) < 1e-6);
    QCOMPARE(info.course, 90.5);
    QCOMPARE(info.heading, 91.0);
    QCOMPARE(info.speed, 5.2);
    QCOMPARE(info.length, 120.0);
    QCOMPARE(info.beam, 15.0);
    QCOMPARE(info.name, QStringLiteral("BANCA RAPIDO"));
    QCOMPARE(info.callsign, QStringLiteral("DU77"));
    QCOMPARE(info.type, 30);
    QCOMPARE(info.navStatus, 7);
}

void AISVesselManagerTest::_decodeMissing()
{
    // Without the flags the course, speed, size and names are not taken
    const AISVessel::Info info = AISVesselManager::decode(aisMessage(1, kHome, 0, "IGNORED", "IGN"));
    QVERIFY(qIsNaN(info.course));
    QVERIFY(qIsNaN(info.speed));
    QVERIFY(qIsNaN(info.length));
    QVERIFY(info.name.isEmpty());
    QVERIFY(info.callsign.isEmpty());

    QVERIFY(!AISVesselManager::decode(aisMessage(2, QGeoCoordinate(), 0)).coordinate.isValid());
}

void AISVesselManagerTest::_closestApproach_data()
{
    QTest::addColumn<double>("bearing");       // of the other craft from the own one
    QTest::addColumn<double>("range");
    QTest::addColumn<double>("ownCourse");
    QTest::addColumn<double>("ownSpeed");
    QTest::addColumn<double>("otherCourse");
    QTest::addColumn<double>("otherSpeed");
    QTest::addColumn<double>("distance");
    QTest::addColumn<double>("time");

    // Head on: 1000 m apart, closing at 10 m/s
    QTest::newRow("head on") << 0.0 << 1000.0 << 0.0 << 5.0 << 180.0 << 5.0 << 0.0 << 100.0;
    // A ship 1000 m north sailing away from a still boat is closest now
    QTest::newRow("moving apart") << 0.0 << 1000.0 << qQNaN() << qQNaN() << 0.0 << 5.0 << 1000.0 << 0.0;
    // A ship 1000 m east heading straight for a still boat at 10 m/s
    QTest::newRow("passing") << 90.0 << 1000.0 << qQNaN() << qQNaN() << 270.0 << 10.0 << 0.0 << 100.0;
    // Both still
    QTest::newRow("still") << 45.0 << 500.0 << qQNaN() << 0.0 << qQNaN() << 0.0 << 500.0 << 0.0;
}

void AISVesselManagerTest::_closestApproach()
{
    QFETCH(double, bearing);
    QFETCH(double, range);
    QFETCH(double, ownCourse);
    QFETCH(double, ownSpeed);
    QFETCH(double, otherCourse);
    QFETCH(double, otherSpeed);
    QFETCH(double, distance);
    QFETCH(double, time);

    const QGeoCoordinate other = kHome.atDistanceAndAzimuth(range, bearing);
    const AISVesselManager::Approach approach =
        AISVesselManager::closestApproach(kHome, ownCourse, ownSpeed, other, otherCourse, otherSpeed);
    QVERIFY2(qAbs(approach.distance - distance) < 2, qPrintable(QString::number(approach.distance)));
    QVERIFY2(qAbs(approach.time - time) < 0.5, qPrintable(QString::number(approach.time)));
}

void AISVesselManagerTest::_isAlert()
{
    AISVesselManager::Approach far;
    far.distance = 2000;
    far.time = 60;
    AISVesselManager::Approach close;
    close.distance = 100;
    close.time = 300;

    QVERIFY(AISVesselManager::isAlert(400, far, 500, 600));     // already within the distance
    QVERIFY(AISVesselManager::isAlert(3000, close, 500, 600));  // will pass within it in time
    QVERIFY(!AISVesselManager::isAlert(3000, close, 500, 120)); // too far ahead to count
    QVERIFY(!AISVesselManager::isAlert(3000, far, 500, 600));
    QVERIFY(!AISVesselManager::isAlert(qQNaN(), AISVesselManager::Approach(), 500, 600));
}

void AISVesselManagerTest::_vesselUpdateKeepsStaticData()
{
    AISVessel::Info first;
    first.mmsi = 7;
    first.name = QStringLiteral("LAGUNA STAR");
    first.coordinate = kHome;
    first.length = 160;
    first.beam = 24;
    first.type = 70;

    AISVessel vessel(first);
    QCOMPARE(vessel.label(), QStringLiteral("LAGUNA STAR"));

    // A position report without the name or size keeps them
    AISVessel::Info position;
    position.mmsi = 7;
    position.coordinate = kHome.atDistanceAndAzimuth(100, 0);
    position.speed = 4;
    vessel.update(position);
    QCOMPARE(vessel.name(), QStringLiteral("LAGUNA STAR"));
    QCOMPARE(vessel.length(), 160.0);
    QCOMPARE(vessel.type(), 70);
    QCOMPARE(vessel.speed(), 4.0);
    QVERIFY(vessel.coordinate().distanceTo(kHome) > 90);
}

void AISVesselManagerTest::_texts()
{
    QCOMPARE(AISVessel::typeTextFor(70), QStringLiteral("Cargo"));
    QCOMPARE(AISVessel::typeTextFor(84), QStringLiteral("Tanker"));
    QCOMPARE(AISVessel::typeTextFor(30), QStringLiteral("Fishing"));
    QCOMPARE(AISVessel::typeTextFor(0), QStringLiteral("Vessel"));
    QCOMPARE(AISVessel::statusTextFor(1), QStringLiteral("At anchor"));
    QVERIFY(AISVessel::statusTextFor(15).isEmpty());

    AISVessel::Info info;
    info.mmsi = 123456789;
    QCOMPARE(AISVessel(info).label(), QStringLiteral("123456789"));
    info.callsign = QStringLiteral("DU1");
    QCOMPARE(AISVessel(info).label(), QStringLiteral("DU1"));
}

UT_REGISTER_TEST(AISVesselManagerTest, TestLabel::Unit)
