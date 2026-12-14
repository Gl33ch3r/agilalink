#include "SimulatedFlightTest.h"

#include <QtCore/QRegularExpression>
#include <QtTest/QSignalSpy>
#include <QtTest/QTest>

#include "BatteryFactGroupListModel.h"
#include "FirmwarePlugin.h"
#include "MissionItem.h"
#include "MissionManager.h"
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

void SimulatedFlightTest::_connect(const QString& airframe, double simulationSpeed)
{
    QSignalSpy spyVehicle(MultiVehicleManager::instance(), &MultiVehicleManager::activeVehicleChanged);
    QVERIFY(spyVehicle.isValid());

    MockConfiguration* const mockConfig = new MockConfiguration(QStringLiteral("Simulated ArduPlane"));
    mockConfig->setFirmwareType(MAV_AUTOPILOT_ARDUPILOTMEGA);
    mockConfig->setVehicleType(MAV_TYPE_FIXED_WING);
    mockConfig->setSimulateFlight(true);
    mockConfig->setSimulatedAirframe(airframe);
    mockConfig->setSimulationSpeed(simulationSpeed);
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

void SimulatedFlightTest::_testMissionFliesAndLands()
{
    // About two minutes of flying, at twenty times real time
    _connect(QStringLiteral("albatross"), 20.0);
    if (QTest::currentTestFailed()) {
        return;
    }
    ignoreLogMessage("Utilities.QGCSensors", QtWarningMsg,
                     QRegularExpression(QStringLiteral("Failed to connect to pressure backend")));
    ignoreLogMessage("Utilities.QGCSensors", QtWarningMsg,
                     QRegularExpression(QStringLiteral("Error Initializing Pressure Sensor")));

    QVERIFY_TRUE_WAIT(vehicle()->homePosition().isValid(), TestTimeout::mediumMs());
    const QGeoCoordinate home = vehicle()->homePosition();
    const QGeoCoordinate north = home.atDistanceAndAzimuth(600.0, 0.0);
    const QGeoCoordinate northEast = north.atDistanceAndAzimuth(600.0, 90.0);

    const auto makeItem = [this](int seq, MAV_CMD command, const QGeoCoordinate& coordinate, double height) {
        MissionItem* const item = new MissionItem(this);
        item->setSequenceNumber(seq);
        item->setCommand(command);
        item->setFrame(MAV_FRAME_GLOBAL_RELATIVE_ALT);
        item->setParam5(coordinate.isValid() ? coordinate.latitude() : 0.0);
        item->setParam6(coordinate.isValid() ? coordinate.longitude() : 0.0);
        item->setParam7(height);
        return item;
    };
    QList<MissionItem*> missionItems;
    missionItems.append(makeItem(0, MAV_CMD_NAV_WAYPOINT, home, 0.0));
    missionItems.append(makeItem(1, MAV_CMD_NAV_TAKEOFF, QGeoCoordinate(), 40.0));
    missionItems.append(makeItem(2, MAV_CMD_NAV_WAYPOINT, north, 60.0));
    missionItems.append(makeItem(3, MAV_CMD_NAV_WAYPOINT, northEast, 60.0));
    missionItems.append(makeItem(4, MAV_CMD_NAV_LAND, home, 0.0));

    MissionManager* const missionManager = vehicle()->missionManager();
    QSignalSpy sendCompleteSpy(missionManager, &MissionManager::sendComplete);
    missionManager->writeMissionItems(missionItems);
    QTRY_COMPARE_WITH_TIMEOUT(sendCompleteSpy.count(), 1, TestTimeout::mediumMs());
    QCOMPARE(sendCompleteSpy.takeFirst().at(0).toBool(), false);

    QList<int> visited;
    (void) connect(missionManager, &MissionManager::currentIndexChanged, this, [&visited](int index) {
        if (visited.isEmpty() || (visited.last() != index)) {
            visited.append(index);
        }
    });

    vehicle()->startMission();
    QVERIFY_TRUE_WAIT(vehicle()->armed(), TestTimeout::mediumMs());
    QVERIFY_TRUE_WAIT(vehicle()->underway(), TestTimeout::longMs());

    // It lands, stops and disarms itself
    QVERIFY_TRUE_WAIT(!vehicle()->armed(), TestTimeout::longMs());
    QVERIFY_TRUE_WAIT(!vehicle()->underway(), TestTimeout::mediumMs());

    // Each item in turn, then back to the start for the next flight
    const QList<int> flown = visited.mid(visited.indexOf(2), 3);
    QCOMPARE(flown, QList<int>({2, 3, 4}));
    QCOMPARE_LE(vehicle()->coordinate().distanceTo(home), 600.0);
    QCOMPARE_LE(vehicle()->altitudeRelative()->rawValue().toDouble(), 1.0);
}
