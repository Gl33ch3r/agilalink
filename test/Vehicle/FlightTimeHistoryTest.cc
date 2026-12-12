#include "FlightTimeHistoryTest.h"

#include <QtTest/QSignalSpy>

#include "FlightTimeHistory.h"

namespace {

FlightTimeHistory::Flight flight(double minutes, double usedPercent)
{
    return {QDateTime::currentDateTime(), minutes * 60, usedPercent};
}

}  // namespace

void FlightTimeHistoryTest::_endurance()
{
    // 10 minutes for half the battery: 20 minutes on a full one
    QCOMPARE(FlightTimeHistory::endurance(flight(10, 50)), 1200.0);
    QVERIFY(qIsNaN(FlightTimeHistory::endurance(flight(2, 50))));
    QVERIFY(qIsNaN(FlightTimeHistory::endurance(flight(10, 5))));
    QVERIFY(qIsNaN(FlightTimeHistory::endurance(flight(10, qQNaN()))));
}

void FlightTimeHistoryTest::_summarize()
{
    QCOMPARE(FlightTimeHistory::summarize({}).count, 0);
    QVERIFY(qIsNaN(FlightTimeHistory::summarize({}).learnedEndurance));

    // Too short flights do not count
    const FlightTimeHistory::Summary few = FlightTimeHistory::summarize({flight(10, 50), flight(1, 5), flight(12, 50)});
    QCOMPARE(few.count, 2);
    QCOMPARE(few.learnedEndurance, 1320.0);
    QVERIFY(qIsNaN(few.trendPercent));

    // Five flights of 20 minutes, then five of 16: the recent ones are 20% shorter
    QList<FlightTimeHistory::Flight> flights;
    for (int i = 0; i < 5; i++) {
        flights.append(flight(10, 50));
    }
    for (int i = 0; i < 5; i++) {
        flights.append(flight(8, 50));
    }
    const FlightTimeHistory::Summary summary = FlightTimeHistory::summarize(flights);
    QCOMPARE(summary.count, 10);
    QCOMPARE(summary.learnedEndurance, 960.0);
    QVERIFY(qAbs(summary.trendPercent + 20.0) < 1e-9);
}

void FlightTimeHistoryTest::_saveAndLoad()
{
    const QString kind = QStringLiteral("unitTestKind");
    FlightTimeHistory::save(kind, {});

    FlightTimeHistory history;
    history.setVehicleKind(kind);
    QCOMPARE(history.flightCount(), 0);

    QSignalSpy historySpy(&history, &FlightTimeHistory::historyChanged);
    FlightTimeHistory::save(kind, {flight(10, 50), flight(15, 50)});
    QCOMPARE(historySpy.count(), 1);
    QCOMPARE(history.flightCount(), 2);
    QCOMPARE(history.learnedEndurance(), 1500.0);

    const QList<FlightTimeHistory::Flight> loaded = FlightTimeHistory::load(kind);
    QCOMPARE(loaded.count(), 2);
    QCOMPARE(loaded[1].seconds, 900.0);
    QCOMPARE(loaded[1].usedPercent, 50.0);

    // Only the latest flights are kept
    QList<FlightTimeHistory::Flight> many;
    for (int i = 0; i < FlightTimeHistory::kMaxFlights + 5; i++) {
        many.append(flight(10, 50));
    }
    FlightTimeHistory::save(kind, many);
    QCOMPARE(FlightTimeHistory::load(kind).count(), FlightTimeHistory::kMaxFlights);

    FlightTimeHistory::save(kind, {});
}

UT_REGISTER_TEST(FlightTimeHistoryTest, TestLabel::Unit, TestLabel::Vehicle)
