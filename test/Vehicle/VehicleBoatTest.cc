#include "VehicleBoatTest.h"

#include <QtTest/QSignalSpy>
#include <QtTest/QTest>

#include "AutoPilotPlugin.h"
#include "MockLink.h"
#include "MultiVehicleManager.h"
#include "Vehicle.h"
#include "VehicleComponent.h"

UT_REGISTER_TEST(VehicleBoatTest, TestLabel::Integration, TestLabel::Vehicle)

void VehicleBoatTest::_boatDetected_data()
{
    QTest::addColumn<int>("firmware");
    QTest::addColumn<int>("vehicleType");
    QTest::addColumn<bool>("expectBoat");

    QTest::addRow("PX4 boat") << int(MAV_AUTOPILOT_PX4) << int(MAV_TYPE_SURFACE_BOAT) << true;
    QTest::addRow("ArduPilot boat") << int(MAV_AUTOPILOT_ARDUPILOTMEGA) << int(MAV_TYPE_SURFACE_BOAT) << true;
    QTest::addRow("ArduPilot rover") << int(MAV_AUTOPILOT_ARDUPILOTMEGA) << int(MAV_TYPE_GROUND_ROVER) << false;
}

void VehicleBoatTest::_boatDetected()
{
    QFETCH(int, firmware);
    QFETCH(int, vehicleType);
    QFETCH(bool, expectBoat);

    if ((firmware == MAV_AUTOPILOT_ARDUPILOTMEGA) && !apmFirmwareSupported()) {
        QSKIP("ArduPilot support not registered in this build");
    }

    QSignalSpy spyVehicle(MultiVehicleManager::instance(), &MultiVehicleManager::activeVehicleChanged);
    QVERIFY(spyVehicle.isValid());

    auto* const mockConfig = new MockConfiguration(QStringLiteral("VehicleBoatTest MockLink"));
    mockConfig->setFirmwareType(static_cast<MAV_AUTOPILOT>(firmware));
    mockConfig->setVehicleType(static_cast<MAV_TYPE>(vehicleType));
    _mockLink = MockLink::startMockLink(mockConfig);
    QVERIFY(_mockLink);

    QVERIFY(UnitTest::waitForSignal(spyVehicle, TestTimeout::longMs(), QStringLiteral("activeVehicleChanged")));
    _vehicle = MultiVehicleManager::instance()->activeVehicle();
    QVERIFY(_vehicle);
    QVERIFY(waitForInitialConnect());

    QCOMPARE(_vehicle->boat(), expectBoat);
    // A boat is still driven as a rover: same modes, missions and setup
    QVERIFY(_vehicle->rover());
    QCOMPARE(_vehicle->vehicleImageOpaque().contains(QStringLiteral("vehicleBoat")), expectBoat);
    QCOMPARE(_vehicle->vehicleImageOutline().contains(QStringLiteral("vehicleBoat")), expectBoat);

    if (firmware == MAV_AUTOPILOT_ARDUPILOTMEGA) {
        bool hasBoatPage = false;
        for (const QVariant& component : _vehicle->autopilotPlugin()->vehicleComponents()) {
            const VehicleComponent* const vehicleComponent = component.value<VehicleComponent*>();
            if (vehicleComponent && (vehicleComponent->name() == QStringLiteral("Boat"))) {
                hasBoatPage = true;
            }
        }
        QCOMPARE(hasBoatPage, expectBoat);
    }
}
