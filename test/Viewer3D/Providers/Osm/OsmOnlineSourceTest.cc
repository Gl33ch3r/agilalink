#include "OsmOnlineSourceTest.h"

#include <QtCore/QDir>
#include <QtCore/QFile>
#include <QtCore/QFileInfo>
#include <QtTest/QSignalSpy>

#include "OsmOnlineSource.h"

namespace {

const QGeoCoordinate kTaguig(14.5243, 121.0792);

}  // namespace

void OsmOnlineSourceTest::_areaCenterIsOnTheGrid()
{
    const QGeoCoordinate center = OsmOnlineSource::areaCenter(kTaguig);
    QCOMPARE(center.latitude(), 14.525);
    QCOMPARE(center.longitude(), 121.08);

    // A place a little way off shares the area, and the area's centre is its own area
    QCOMPARE(OsmOnlineSource::areaCenter(QGeoCoordinate(14.5236, 121.0811)), center);
    QCOMPARE(OsmOnlineSource::areaCenter(center), center);
    QCOMPARE(OsmOnlineSource::cacheFilePath(OsmOnlineSource::areaCenter(center)),
             OsmOnlineSource::cacheFilePath(center));
}

void OsmOnlineSourceTest::_areaBoundsSpanTheArea()
{
    const QGeoCoordinate center = OsmOnlineSource::areaCenter(kTaguig);
    const auto [southWest, northEast] = OsmOnlineSource::areaBounds(center);
    QVERIFY(southWest.latitude() < center.latitude());
    QVERIFY(southWest.longitude() < center.longitude());
    QVERIFY(northEast.latitude() > center.latitude());
    QVERIFY(northEast.longitude() > center.longitude());

    const double width = QGeoCoordinate(center.latitude(), southWest.longitude())
                             .distanceTo(QGeoCoordinate(center.latitude(), northEast.longitude()));
    QVERIFY(qAbs(width - (2 * OsmOnlineSource::kHalfSizeMeters)) < 5.0);
}

void OsmOnlineSourceTest::_queryAsksForBuildingsInTheArea()
{
    const QString query = OsmOnlineSource::overpassQuery(QGeoCoordinate(14.5, 121.0), QGeoCoordinate(14.6, 121.1));
    QVERIFY(query.startsWith(QStringLiteral("[out:xml]")));
    QVERIFY(query.contains(QStringLiteral("[bbox:14.500000,121.000000,14.600000,121.100000]")));
    QVERIFY(query.contains(QStringLiteral("way[\"building\"]")));
    QVERIFY(query.contains(QStringLiteral("relation[\"building\"]")));
    // The nodes of the buildings' outlines come with them
    QVERIFY(query.contains(QStringLiteral("(._;>;)")));
}

void OsmOnlineSourceTest::_replyGetsTheAreaBounds()
{
    const QByteArray reply = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
                             "<osm version=\"0.6\" generator=\"Overpass API\">\n"
                             "  <node id=\"1\" lat=\"14.52\" lon=\"121.07\"/>\n"
                             "</osm>\n";
    const QByteArray data =
        OsmOnlineSource::osmFileData(reply, QGeoCoordinate(14.5, 121.0), QGeoCoordinate(14.6, 121.1));
    QVERIFY(data.contains("<bounds minlat=\"14.500000\" minlon=\"121.000000\" maxlat=\"14.600000\" maxlon=\"121.100000\"/>"));
    QVERIFY(data.indexOf("<bounds") > data.indexOf("<osm"));
    QVERIFY(data.indexOf("<bounds") < data.indexOf("<node"));

    // A reply with bounds keeps them
    const QByteArray withBounds = "<osm><bounds minlat=\"1\" minlon=\"2\" maxlat=\"3\" maxlon=\"4\"/></osm>";
    QCOMPARE(OsmOnlineSource::osmFileData(withBounds, QGeoCoordinate(14.5, 121.0), QGeoCoordinate(14.6, 121.1)),
             withBounds);
}

void OsmOnlineSourceTest::_replyWithoutOsmDataIsRejected()
{
    const QGeoCoordinate southWest(14.5, 121.0);
    const QGeoCoordinate northEast(14.6, 121.1);
    QVERIFY(OsmOnlineSource::osmFileData(QByteArray("<html><body>Too many requests</body></html>"), southWest,
                                         northEast)
                .isEmpty());
    QVERIFY(OsmOnlineSource::osmFileData(QByteArray(), southWest, northEast).isEmpty());
    QVERIFY(OsmOnlineSource::osmFileData(
                QByteArray("<osm><remark>runtime error: Query timed out</remark></osm>"), southWest, northEast)
                .isEmpty());
}

void OsmOnlineSourceTest::_cachedAreaLoadsWithoutNetwork()
{
    const QGeoCoordinate center = OsmOnlineSource::areaCenter(QGeoCoordinate(-35.3633, 149.1652));
    const QString filePath = OsmOnlineSource::cacheFilePath(center);
    QVERIFY(QDir().mkpath(QFileInfo(filePath).absolutePath()));
    QFile file(filePath);
    QVERIFY(file.open(QIODevice::WriteOnly));
    QVERIFY(file.write("<osm></osm>") > 0);
    file.close();

    OsmOnlineSource source;
    QSignalSpy loadedSpy(&source, &OsmOnlineSource::loaded);
    QVERIFY(loadedSpy.isValid());
    source.load(QGeoCoordinate(-35.3640, 149.1660));
    QVERIFY(!source.loading());
    QVERIFY(loadedSpy.wait(2000));
    QCOMPARE(loadedSpy.first().first().toString(), filePath);

    QVERIFY(QFile::remove(filePath));
}

void OsmOnlineSourceTest::_cancelledCachedLoadIsDropped()
{
    const QGeoCoordinate center = OsmOnlineSource::areaCenter(QGeoCoordinate(-35.3633, 149.1652));
    const QString filePath = OsmOnlineSource::cacheFilePath(center);
    QVERIFY(QDir().mkpath(QFileInfo(filePath).absolutePath()));
    QFile file(filePath);
    QVERIFY(file.open(QIODevice::WriteOnly));
    QVERIFY(file.write("<osm></osm>") > 0);
    file.close();

    OsmOnlineSource source;
    QSignalSpy loadedSpy(&source, &OsmOnlineSource::loaded);
    QVERIFY(loadedSpy.isValid());
    source.load(center);
    source.cancel();
    QVERIFY(!loadedSpy.wait(200));
    QCOMPARE(loadedSpy.count(), 0);

    QVERIFY(QFile::remove(filePath));
}

UT_REGISTER_TEST(OsmOnlineSourceTest, TestLabel::Unit)
