#include "NoFlyZonesTest.h"

#include <QtTest/QSignalSpy>

#include "Fact.h"
#include "NoFlyZones.h"
#include "PlanViewSettings.h"
#include "SettingsManager.h"

namespace {

const QGeoCoordinate kNaia(14.5086, 121.0194);

}  // namespace

void NoFlyZonesTest::_cellOf()
{
    QCOMPARE(NoFlyZones::cellOf(kNaia), QPoint(121, 14));
    QCOMPARE(NoFlyZones::cellOf(QGeoCoordinate(-33.9, -70.8)), QPoint(-71, -34));
}

void NoFlyZonesTest::_overpassQuery()
{
    const QString query = NoFlyZones::overpassQuery(QPoint(121, 14));
    QVERIFY(query.startsWith(QStringLiteral("[out:json]")));
    QVERIFY(query.contains(QStringLiteral("\"aeroway\"=\"aerodrome\"")));
    // South, west, north and east with the margin around the cell
    QVERIFY(query.contains(QStringLiteral("(13.75,120.75,15.25,122.25)")));
    QVERIFY(query.contains(QStringLiteral("out center tags")));
}

void NoFlyZonesTest::_parseReply()
{
    const QByteArray reply = R"({"version":0.6,"elements":[
        {"type":"way","id":1,"center":{"lat":14.5086,"lon":121.0194},
         "tags":{"aeroway":"aerodrome","name":"Ninoy Aquino International Airport","icao":"RPLL","iata":"MNL"}},
        {"type":"node","id":2,"lat":14.65,"lon":121.1,"tags":{"aeroway":"aerodrome","iata":"XYZ"}},
        {"type":"node","id":3,"lat":14.7,"lon":121.2,"tags":{"aeroway":"aerodrome","name":"Old strip","disused":"yes"}},
        {"type":"node","id":4,"lat":14.8,"lon":121.3,"tags":{"aeroway":"aerodrome","name":"Farm strip","name:en":"Farm airstrip"}},
        {"type":"relation","id":5,"tags":{"aeroway":"aerodrome","name":"No position"}}
    ]})";
    const std::optional<QList<NoFlyZones::Airport>> airports = NoFlyZones::parseReply(reply);
    QVERIFY(airports.has_value());
    QCOMPARE(airports->count(), 3);
    QCOMPARE(airports->at(0).name, QStringLiteral("Ninoy Aquino International Airport"));
    QCOMPARE(airports->at(0).code, QStringLiteral("RPLL"));
    QCOMPARE(airports->at(0).coordinate, kNaia);
    QCOMPARE(airports->at(1).name, QStringLiteral("XYZ"));
    QCOMPARE(airports->at(1).code, QStringLiteral("XYZ"));
    QCOMPARE(airports->at(2).name, QStringLiteral("Farm airstrip"));
    QVERIFY(airports->at(2).code.isEmpty());
}

void NoFlyZonesTest::_parseReplyNotOverpass()
{
    QVERIFY(!NoFlyZones::parseReply(QByteArray()).has_value());
    QVERIFY(!NoFlyZones::parseReply(QByteArray("<html>busy</html>")).has_value());
    QVERIFY(!NoFlyZones::parseReply(QByteArray(R"({"remark":"runtime error"})")).has_value());
    const std::optional<QList<NoFlyZones::Airport>> none = NoFlyZones::parseReply(QByteArray(R"({"elements":[]})"));
    QVERIFY(none.has_value());
    QVERIFY(none->isEmpty());
}

void NoFlyZonesTest::_distanceToSegment()
{
    const QGeoCoordinate north = kNaia.atDistanceAndAzimuth(5000, 0);
    const QGeoCoordinate east = kNaia.atDistanceAndAzimuth(3000, 90);
    const QGeoCoordinate farEast = kNaia.atDistanceAndAzimuth(9000, 90);

    // Closest to an end of the segment
    QVERIFY(qAbs(NoFlyZones::distanceToSegment(kNaia, north, north.atDistanceAndAzimuth(4000, 0)) - 5000) < 5);
    // Closest to a point along the segment, passing the airport at 5 km
    const QGeoCoordinate start = north.atDistanceAndAzimuth(6000, 270);
    const QGeoCoordinate end = north.atDistanceAndAzimuth(6000, 90);
    QVERIFY(qAbs(NoFlyZones::distanceToSegment(kNaia, start, end) - 5000) < 5);
    // A segment through the airport
    QVERIFY(NoFlyZones::distanceToSegment(kNaia, east.atDistanceAndAzimuth(6000, 270), east) < 5);
    QVERIFY(qAbs(NoFlyZones::distanceToSegment(kNaia, east, farEast) - 3000) < 5);
}

void NoFlyZonesTest::_findConflicts()
{
    const QList<NoFlyZones::Airport> airports = {
        {QStringLiteral("Far"), QString(), kNaia.atDistanceAndAzimuth(40000, 180)},
        {QStringLiteral("NAIA"), QStringLiteral("RPLL"), kNaia},
        {QStringLiteral("Near"), QString(), kNaia.atDistanceAndAzimuth(20000, 0)},
    };

    // North along a line 4 km east of NAIA, then on to 8 km east of the second airport
    const QGeoCoordinate start = kNaia.atDistanceAndAzimuth(4000, 90).atDistanceAndAzimuth(3000, 180);
    const QGeoCoordinate middle = kNaia.atDistanceAndAzimuth(4000, 90).atDistanceAndAzimuth(3000, 0);
    const QGeoCoordinate end = kNaia.atDistanceAndAzimuth(20000, 0).atDistanceAndAzimuth(8000, 90);
    const QList<NoFlyZones::Conflict> conflicts = NoFlyZones::findConflicts({start, middle, end}, airports, 10000);
    QCOMPARE(conflicts.count(), 2);
    QCOMPARE(conflicts[0].airport, 1);
    QCOMPARE(conflicts[0].leg, 0);
    QVERIFY(qAbs(conflicts[0].distance - 4000) < 10);
    QCOMPARE(conflicts[1].airport, 2);
    QCOMPARE(conflicts[1].leg, 1);
    QVERIFY(conflicts[1].distance < 10000);

    // A single point: a vehicle
    QCOMPARE(NoFlyZones::findConflicts({kNaia.atDistanceAndAzimuth(2000, 45)}, airports, 10000).count(), 1);
    QVERIFY(NoFlyZones::findConflicts({}, airports, 10000).isEmpty());
    QVERIFY(NoFlyZones::findConflicts({start, middle, end}, airports, 1000).isEmpty());
}

void NoFlyZonesTest::_radiusFollowsSetting()
{
    PlanViewSettings* const settings = SettingsManager::instance()->planViewSettings();
    const QVariant previous = settings->airportDistance()->rawValue();
    settings->airportDistance()->setRawValue(7000);

    NoFlyZones zones;
    QSignalSpy radiusSpy(&zones, &NoFlyZones::radiusChanged);
    settings->airportDistance()->setRawValue(5000);
    QCOMPARE(radiusSpy.count(), 1);
    QCOMPARE(zones.radius(), 5000.0);
    // Unit tests stay off the network
    zones.setCoordinate(kNaia);
    QVERIFY(!zones.loading());

    settings->airportDistance()->setRawValue(previous);
}

void NoFlyZonesTest::_seaports()
{
    // Ports and harbours instead of airfields
    const QString query = NoFlyZones::overpassQuery(QPoint(120, 14), NoFlyZones::Seaports);
    QVERIFY(query.contains(QStringLiteral("\"landuse\"=\"port\"")));
    QVERIFY(query.contains(QStringLiteral("\"seamark:type\"=\"harbour\"")));
    QVERIFY(!query.contains(QStringLiteral("aerodrome")));

    const QByteArray reply = R"({"elements":[
        {"type":"way","id":1,"center":{"lat":14.585,"lon":120.965},"tags":{"landuse":"port","name":"Port of Manila","ref:locode":"PHMNL"}},
        {"type":"node","id":2,"lat":14.48,"lon":120.90,"tags":{"seamark:type":"harbour"}}
    ]})";
    const std::optional<QList<NoFlyZones::Airport>> ports = NoFlyZones::parseReply(reply, NoFlyZones::Seaports);
    QVERIFY(ports.has_value());
    QCOMPARE(ports->count(), 2);
    QCOMPARE(ports->at(0).name, QStringLiteral("Port of Manila"));
    QCOMPARE(ports->at(0).code, QStringLiteral("PHMNL"));
    QCOMPARE(ports->at(1).name, QStringLiteral("Port"));

    // The seaport distance applies once the kind is seaports
    PlanViewSettings* const settings = SettingsManager::instance()->planViewSettings();
    const QVariant previous = settings->seaportDistance()->rawValue();
    settings->seaportDistance()->setRawValue(1500);
    NoFlyZones zones;
    QSignalSpy radiusSpy(&zones, &NoFlyZones::radiusChanged);
    zones.setKind(NoFlyZones::Seaports);
    QCOMPARE(radiusSpy.count(), 1);
    QCOMPARE(zones.radius(), 1500.0);
    QCOMPARE(zones.enabled(), settings->seaportZones()->rawValue().toBool());
    settings->seaportDistance()->setRawValue(previous);
}

UT_REGISTER_TEST(NoFlyZonesTest, TestLabel::Unit, TestLabel::Utilities)
