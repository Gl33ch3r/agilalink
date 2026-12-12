#include "ReturnHomeCheckTest.h"

#include "ReturnHomeCheck.h"

void ReturnHomeCheckTest::_timeToHome()
{
    // 1 km at 10 m/s in still air, then 50 m down at 2 m/s
    QCOMPARE(ReturnHomeCheck::timeToHome(1000, 90, 10, 0, 0, 50, 2), 125.0);
    // A vehicle that descends on the way
    QCOMPARE(ReturnHomeCheck::timeToHome(1000, 90, 10, 0, 0, 50, 0), 100.0);
    // Into a 5 m/s wind from the east the flight takes twice as long
    QCOMPARE(ReturnHomeCheck::timeToHome(1000, 90, 10, 5, 90, 0, 2), 200.0);
    // Unknown wind counts as still air
    QCOMPARE(ReturnHomeCheck::timeToHome(1000, 90, 10, qQNaN(), qQNaN(), 0, 2), 100.0);
    QVERIFY(qIsInf(ReturnHomeCheck::timeToHome(1000, 90, 10, 12, 90, 0, 2)));
    QVERIFY(qIsNaN(ReturnHomeCheck::timeToHome(1000, 90, 0, 0, 0, 0, 2)));
}

void ReturnHomeCheckTest::_timeLeft()
{
    // The battery's estimate of 600 s to empty at 60%, of which a 30% reserve is not flown
    QCOMPARE(ReturnHomeCheck::timeLeft(60, 600, 1200, 30), 300.0);
    // Without one, from 20 minutes on a full battery
    QCOMPARE(ReturnHomeCheck::timeLeft(60, qQNaN(), 1200, 30), 360.0);
    QCOMPARE(ReturnHomeCheck::timeLeft(60, 0, 1200, 30), 360.0);
    QCOMPARE(ReturnHomeCheck::timeLeft(20, qQNaN(), 1200, 30), 0.0);
    QVERIFY(qIsNaN(ReturnHomeCheck::timeLeft(qQNaN(), 600, 1200, 30)));
}

void ReturnHomeCheckTest::_levelFor_data()
{
    QTest::addColumn<double>("timeToHome");
    QTest::addColumn<double>("timeLeft");
    QTest::addColumn<int>("level");

    QTest::newRow("plenty") << 60.0 << 600.0 << int(ReturnHomeCheck::LevelOk);
    QTest::newRow("two minutes spare") << 60.0 << 170.0 << int(ReturnHomeCheck::LevelSoon);
    QTest::newRow("half the way home spare") << 600.0 << 850.0 << int(ReturnHomeCheck::LevelSoon);
    QTest::newRow("more than half spare") << 600.0 << 950.0 << int(ReturnHomeCheck::LevelOk);
    QTest::newRow("just enough") << 300.0 << 320.0 << int(ReturnHomeCheck::LevelNow);
    QTest::newRow("not enough") << 300.0 << 200.0 << int(ReturnHomeCheck::LevelNow);
    QTest::newRow("too windy") << qInf() << 600.0 << int(ReturnHomeCheck::LevelNow);
    QTest::newRow("unknown") << qQNaN() << 600.0 << int(ReturnHomeCheck::LevelOk);
}

void ReturnHomeCheckTest::_levelFor()
{
    QFETCH(double, timeToHome);
    QFETCH(double, timeLeft);
    QFETCH(int, level);

    QCOMPARE(int(ReturnHomeCheck::levelFor(timeToHome, timeLeft)), level);
}

UT_REGISTER_TEST(ReturnHomeCheckTest, TestLabel::Unit, TestLabel::Vehicle)
