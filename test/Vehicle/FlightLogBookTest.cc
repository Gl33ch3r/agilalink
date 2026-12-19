#include "FlightLogBookTest.h"

#include <QtTest/QSignalSpy>

#include "FlightLogBook.h"

namespace {

/// Points due north of the equator, @p spacing m apart
QList<QGeoCoordinate> northTrack(int count, double spacing)
{
    QList<QGeoCoordinate> track;
    const QGeoCoordinate start(0, 0);
    for (int i = 0; i < count; i++) {
        track.append(start.atDistanceAndAzimuth(i * spacing, 0));
    }
    return track;
}

FlightLogBook::Flight flight(const QString& title, double seconds, const QDateTime& date = QDateTime::currentDateTime())
{
    FlightLogBook::Flight result;
    result.date = date;
    result.title = title;
    result.kind = QStringLiteral("fixedWing");
    result.seconds = seconds;
    result.distance = 1000;
    result.maxAltitude = 120;
    result.usedPercent = 30;
    result.track = northTrack(3, 500);
    return result;
}

}  // namespace

void FlightLogBookTest::_thinned()
{
    const QList<QGeoCoordinate> track = northTrack(1000, 1);

    // Short tracks are kept as they are
    QCOMPARE(FlightLogBook::thinned(track.first(10), 120).count(), 10);

    const QList<QGeoCoordinate> thinned = FlightLogBook::thinned(track, 120);
    QCOMPARE(thinned.count(), 120);
    QCOMPARE(thinned.first(), track.first());
    QCOMPARE(thinned.last(), track.last());
}

void FlightLogBookTest::_trackLength()
{
    QCOMPARE(FlightLogBook::trackLength({}), 0.0);
    QVERIFY(qAbs(FlightLogBook::trackLength(northTrack(11, 100)) - 1000.0) < 0.5);
}

void FlightLogBookTest::_saveAndLoad()
{
    FlightLogBook::save({});

    FlightLogBook logBook;
    QCOMPARE(logBook.flights().count(), 0);

    QSignalSpy flightsSpy(&logBook, &FlightLogBook::flightsChanged);
    FlightLogBook::Flight unknownBattery = flight(QStringLiteral("Second"), 600);
    unknownBattery.usedPercent = qQNaN();
    FlightLogBook::save({flight(QStringLiteral("First"), 300), unknownBattery});
    QCOMPARE(flightsSpy.count(), 1);

    // Newest first
    QCOMPARE(logBook.flights().count(), 2);
    const QVariantMap newest = logBook.flights().first().toMap();
    QCOMPARE(newest.value(QStringLiteral("title")).toString(), QStringLiteral("Second"));
    QCOMPARE(newest.value(QStringLiteral("seconds")).toDouble(), 600.0);
    QVERIFY(qIsNaN(newest.value(QStringLiteral("usedPercent")).toDouble()));
    QCOMPARE(newest.value(QStringLiteral("track")).toList().count(), 3);
    QCOMPARE(logBook.monthSeconds(), 900.0);
    QCOMPARE(logBook.monthDistance(), 2000.0);

    const QList<FlightLogBook::Flight> loaded = FlightLogBook::load();
    QCOMPARE(loaded.count(), 2);
    QCOMPARE(loaded.first().maxAltitude, 120.0);
    QCOMPARE(loaded.first().usedPercent, 30.0);
    QVERIFY(qAbs(loaded.first().track.last().distanceTo(northTrack(3, 500).last())) < 0.5);

    // A flight in an earlier month does not count towards this one
    FlightLogBook::save({flight(QStringLiteral("Old"), 300, QDateTime::currentDateTime().addMonths(-2))});
    QCOMPARE(logBook.monthSeconds(), 0.0);

    // Only the latest flights are kept
    QList<FlightLogBook::Flight> many;
    for (int i = 0; i < FlightLogBook::kMaxFlights + 5; i++) {
        many.append(flight(QStringLiteral("Many"), 60));
    }
    FlightLogBook::save(many);
    QCOMPARE(FlightLogBook::load().count(), FlightLogBook::kMaxFlights);

    FlightLogBook::save({});
}

void FlightLogBookTest::_removeFlight()
{
    FlightLogBook::save(
        {flight(QStringLiteral("A"), 60), flight(QStringLiteral("B"), 60), flight(QStringLiteral("C"), 60)});

    FlightLogBook logBook;
    // Index 1 of the newest-first list is B
    logBook.removeFlight(1);
    QCOMPARE(logBook.flights().count(), 2);
    QCOMPARE(logBook.flights().at(0).toMap().value(QStringLiteral("title")).toString(), QStringLiteral("C"));
    QCOMPARE(logBook.flights().at(1).toMap().value(QStringLiteral("title")).toString(), QStringLiteral("A"));

    // Out of range does nothing
    logBook.removeFlight(5);
    logBook.removeFlight(-1);
    QCOMPARE(logBook.flights().count(), 2);

    FlightLogBook::save({});
}

void FlightLogBookTest::_finishLogsFlight()
{
    FlightLogBook::save({});
    FlightLogBook logBook;

    // Armed too briefly: nothing is logged
    logBook._recording = true;
    logBook._current = FlightLogBook::Flight();
    logBook._current.date = QDateTime::currentDateTime().addSecs(-2);
    logBook._finish();
    QCOMPARE(logBook.flights().count(), 0);

    // A minute's flight along a long track: logged with the track's length and a thinned track
    logBook._recording = true;
    logBook._current = FlightLogBook::Flight();
    logBook._current.date = QDateTime::currentDateTime().addSecs(-60);
    logBook._current.title = QStringLiteral("Fixed wing");
    logBook._current.track = northTrack(500, 10);
    logBook._finish();
    QVERIFY(!logBook._recording);
    QCOMPARE(logBook.flights().count(), 1);

    const QVariantMap logged = logBook.flights().first().toMap();
    QVERIFY(logged.value(QStringLiteral("seconds")).toDouble() >= 60);
    QVERIFY(qAbs(logged.value(QStringLiteral("distance")).toDouble() - 4990.0) < 1.0);
    QCOMPARE(logged.value(QStringLiteral("track")).toList().count(), FlightLogBook::kMaxTrackPoints);

    FlightLogBook::save({});
}

UT_REGISTER_TEST(FlightLogBookTest, TestLabel::Unit, TestLabel::Vehicle)
