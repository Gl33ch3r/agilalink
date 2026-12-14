#include "SimulatedFlightTest.h"

#include <QtCore/QRegularExpression>
#include <QtTest/QSignalSpy>
#include <QtTest/QTest>

#include "BatteryFactGroupListModel.h"
#include "FirmwarePlugin.h"
#include "MockLink.h"
#include "MultiVehicleManager.h"
#include "Vehicle.h"

UT_REGISTER_TEST(SimulatedFlightTest, TestLabel::Integration, TestLabel::Vehicle)

void SimulatedFlightTest::init()
{
    if (!apmFirmwareSupported()) {
        QSKIP("ArduPilot support not registered in this build");
    }

    VehicleTestManualConnect::init();
}

void SimulatedFlightTest::_connect(const QString& airframe)
{
    QSignalSpy spyVehicle(MultiVehicleManager::instance(), &MultiVehicleManager::activeVehicleChanged);
    QVERIFY(spyVehicle.isValid());

    MockConfiguration* const mockConfig = new MockConfiguration(QStringLiteral("Simulated ArduPlane"));
    mockConfig->setFirmwareType(MAV_AUTOPILOT_ARDUPILOTMEGA);
    mockConfig->setVehicleType(MAV_TYPE_FIXED_WING);
    mockConfig->setSimulateFlight(true);
    mockConfig->setSimulatedAirframe(airframe);
    _mockLink = MockLink::startMockLink(mockConfig);
    QVERIFY(_mockLink);
    (void) connect(_mockLink, &QObject::destroyed, this, [this]() { _mockLink = nullptr; });

    QVERIFY(UnitTest::waitForSignal(spyVehicle, TestTimeout::longMs(), QStringLiteral("activeVehicleChanged")));
    _vehicle = MultiVehicleManager::instance()->activeVehicle();
    QVERIFY(_vehicle);
    QSignalSpy spyConnect(_vehicle, &Vehicle::initialConnectComplete);
    QVERIFY(spyConnect.isValid());
    QVERIFY(UnitTest::waitForSignal(spyConnect, TestTimeout::longMs(), QStringLiteral("initialConnectComplete")));
}

void SimulatedFlightTest::_testTakeoffClimbs()
{
    _connect(QStringLiteral("albatross"));
    if (QTest::currentTestFailed()) {
        return;
    }

    // The airborne transition creates QGCPressure, which warns on hosts without a pressure backend
    ignoreLogMessage("Utilities.QGCSensors", QtWarningMsg,
                     QRegularExpression(QStringLiteral("Failed to connect to pressure backend")));
    ignoreLogMessage("Utilities.QGCSensors", QtWarningMsg,
                     QRegularExpression(QStringLiteral("Error Initializing Pressure Sensor")));

    // Parked until told to fly
    QVERIFY(!vehicle()->underway());
    vehicle()->startTakeoff();
    QCOMPARE(vehicle()->flightMode(), vehicle()->firmwarePlugin()->takeOffFlightMode());
    QVERIFY_TRUE_WAIT(vehicle()->armed(), TestTimeout::mediumMs());

    // Launched, it climbs away, reporting what it does
    QVERIFY_TRUE_WAIT(vehicle()->altitudeRelative()->rawValue().toDouble() > 5.0, TestTimeout::longMs());
    QVERIFY_TRUE_WAIT(vehicle()->underway(), TestTimeout::mediumMs());
    QCOMPARE_GT(vehicle()->airSpeed()->rawValue().toDouble(), 10.0);
    QCOMPARE_GT(vehicle()->groundSpeed()->rawValue().toDouble(), 10.0);
    QCOMPARE_GT(vehicle()->coordinate().distanceTo(vehicle()->homePosition()), 20.0);
}

void SimulatedFlightTest::_testReaperReportsFuelTank()
{
    _connect(QStringLiteral("mq9"));
    if (QTest::currentTestFailed()) {
        return;
    }

    // One full tank, reported the way ArduPilot reports fuel: a battery with no cell voltages
    QVERIFY_TRUE_WAIT(vehicle()->batteries()->count() == 1, TestTimeout::mediumMs());
    BatteryFactGroup* const tank = vehicle()->batteries()->value<BatteryFactGroup*>(0);
    QVERIFY(tank);
    QVERIFY_TRUE_WAIT(tank->percentRemaining()->rawValue().toInt() == 100, TestTimeout::mediumMs());
    QCOMPARE(tank->type()->rawValue().toInt(), static_cast<int>(MAV_BATTERY_TYPE_UNKNOWN));
    QCOMPARE(tank->function()->rawValue().toInt(), static_cast<int>(MAV_BATTERY_FUNCTION_PROPULSION));
    QCOMPARE_GT(tank->timeRemaining()->rawValue().toDouble(), 20.0 * 3600);
}
