#include "MissionEnduranceTest.h"

#include <QtTest/QSignalSpy>

#include "Fact.h"
#include "MissionEndurance.h"
#include "MissionFlightStatusCalculator.h"
#include "PlanViewSettings.h"
#include "SettingsManager.h"

void MissionEnduranceTest::_evaluate_data()
{
    QTest::addColumn<double>("missionTime");
    QTest::addColumn<double>("batteryPercent");
    QTest::addColumn<double>("availableTime");
    QTest::addColumn<int>("batteriesNeeded");
    QTest::addColumn<bool>("passed");

    // 20 minutes on a full battery with a 25% reserve: 15 minutes usable
    QTest::newRow("fits") << 600.0 << qQNaN() << 900.0 << 1 << true;
    QTest::newRow("exactly") << 900.0 << qQNaN() << 900.0 << 1 << true;
    QTest::newRow("two batteries") << 1200.0 << qQNaN() << 900.0 << 2 << false;
    QTest::newRow("three batteries") << 2000.0 << qQNaN() << 900.0 << 3 << false;
    QTest::newRow("part charged") << 600.0 << 50.0 << 300.0 << 2 << false;
    QTest::newRow("below reserve") << 60.0 << 20.0 << 0.0 << 2 << false;
    QTest::newRow("no mission") << 0.0 << qQNaN() << 900.0 << 0 << true;
    QTest::newRow("wind too strong") << qInf() << qQNaN() << 900.0 << 0 << false;
}

void MissionEnduranceTest::_evaluate()
{
    QFETCH(double, missionTime);
    QFETCH(double, batteryPercent);
    QFETCH(double, availableTime);
    QFETCH(int, batteriesNeeded);
    QFETCH(bool, passed);

    const MissionEndurance::Result result = MissionEndurance::evaluate(missionTime, 1200, batteryPercent, 25);
    QCOMPARE(result.availableTime, availableTime);
    QCOMPARE(result.batteriesNeeded, batteriesNeeded);
    QCOMPARE(result.passed, passed);
}

void MissionEnduranceTest::_windTimeFactor_data()
{
    QTest::addColumn<double>("course");
    QTest::addColumn<double>("windSpeed");
    QTest::addColumn<double>("expected");

    // 10 m/s airspeed, wind from the north
    QTest::newRow("still air") << 0.0 << 0.0 << 1.0;
    QTest::newRow("headwind") << 0.0 << 5.0 << 2.0;
    QTest::newRow("tailwind") << 180.0 << 5.0 << (10.0 / 15.0);
    QTest::newRow("crosswind") << 90.0 << 6.0 << 1.25;
    QTest::newRow("back and forth") << qQNaN() << 5.0 << (100.0 / 75.0);
    QTest::newRow("headwind too strong") << 0.0 << 10.0 << qInf();
    QTest::newRow("crosswind too strong") << 270.0 << 12.0 << qInf();
    QTest::newRow("back and forth too strong") << qQNaN() << 11.0 << qInf();
}

void MissionEnduranceTest::_windTimeFactor()
{
    QFETCH(double, course);
    QFETCH(double, windSpeed);
    QFETCH(double, expected);

    const double factor = MissionFlightStatusCalculator::windTimeFactor(10, course, windSpeed, 0);
    if (qIsInf(expected)) {
        QVERIFY(qIsInf(factor));
    } else {
        QVERIFY2(qAbs(factor - expected) < 1e-9, qPrintable(QString::number(factor)));
    }
}

void MissionEnduranceTest::_enduranceFollowsVehicleKind()
{
    PlanViewSettings* const settings = SettingsManager::instance()->planViewSettings();

    MissionEndurance endurance;
    endurance.setVehicleKind(QStringLiteral("fixedWing"));
    QCOMPARE(endurance.enduranceTime(), settings->enduranceFixedWing()->rawValue().toDouble() * 60);
    endurance.setVehicleKind(QStringLiteral("sub"));
    QCOMPARE(endurance.enduranceTime(), settings->enduranceOther()->rawValue().toDouble() * 60);

    endurance.setVehicleKind(QStringLiteral("boat"));
    const QVariant previous = settings->enduranceBoat()->rawValue();
    settings->enduranceBoat()->setRawValue(10);
    endurance.setMissionTime(60 * 60);
    QVERIFY(!endurance.passed());
    QVERIFY(endurance.batteriesNeeded() > 1);

    QSignalSpy resultSpy(&endurance, &MissionEndurance::resultChanged);
    settings->enduranceBoat()->setRawValue(600);
    QCOMPARE(resultSpy.count(), 1);
    QVERIFY(endurance.passed());
    QCOMPARE(endurance.batteriesNeeded(), 1);

    settings->enduranceBoat()->setRawValue(previous);
}

UT_REGISTER_TEST(MissionEnduranceTest, TestLabel::Unit, TestLabel::MissionManager)
