#include "FlyViewHoldUITest.h"

#include <QtQuick/QQuickItem>
#include <QtTest/QTest>

#include "MockConfiguration.h"
#include "MockLink.h"
#include "Vehicle.h"

UT_REGISTER_TEST(FlyViewHoldUITest, TestLabel::Integration)

void FlyViewHoldUITest::_testHoldsWithoutAltitude_data()
{
    QTest::addColumn<int>("firmware");
    QTest::addColumn<int>("vehicleType");

    QTest::addRow("ArduSub") << int(MAV_AUTOPILOT_ARDUPILOTMEGA) << int(MAV_TYPE_SUBMARINE);
    QTest::addRow("PX4 boat") << int(MAV_AUTOPILOT_PX4) << int(MAV_TYPE_SURFACE_BOAT);
}

void FlyViewHoldUITest::_testHoldsWithoutAltitude()
{
    QFETCH(int, firmware);
    QFETCH(int, vehicleType);

    if ((firmware == MAV_AUTOPILOT_ARDUPILOTMEGA) && !apmFirmwareSupported()) {
        QSKIP("ArduPilot support not registered in this build");
    }

    runWithMockLink(
        [firmware, vehicleType] {
            auto* const mockConfig = new MockConfiguration(QStringLiteral("Hold MockLink"));
            mockConfig->setFirmwareType(static_cast<MAV_AUTOPILOT>(firmware));
            mockConfig->setVehicleType(static_cast<MAV_TYPE>(vehicleType));
            return MockLink::startMockLink(mockConfig);
        },
        [this](QPointer<MockLink> mockLink, Vehicle* vehicle) {
            const QString holdMode = vehicle->pauseFlightMode();
            QVERIFY2(!holdMode.isEmpty(), "No hold mode");

            // Boats and subs are under way as soon as they are armed
            vehicle->setArmed(true, false /* showError */);
            QVERIFY_TRUE_WAIT(vehicle->armed(), TestTimeout::mediumMs());
            QVERIFY_TRUE_WAIT(vehicle->underway(), TestTimeout::mediumMs());

            QQuickItem* const holdButton =
                findVisibleItem(_rootItem, QStringLiteral("flyToolStrip_pauseButton"), TestTimeout::mediumMs());
            QVERIFY2(holdButton, "Hold not in the action bar");
            QCOMPARE(holdButton->property("text").toString(), QStringLiteral("Hold"));
            QTRY_VERIFY_WITH_TIMEOUT(holdButton->isEnabled(), TestTimeout::mediumMs());
            QVERIFY(clickButton(QStringLiteral("flyToolStrip_pauseButton")));

            QQuickItem* const confirmButton =
                findVisibleItem(_rootItem, QStringLiteral("guidedActionConfirmButton"), TestTimeout::mediumMs());
            QVERIFY2(confirmButton, "Hold confirmation never shown");
            // The guided altitude starts at the minimum altitude, above a sub's depth, and would raise it
            QVERIFY(verifyVisibility(QStringLiteral("guidedValueSlider"), false, QStringLiteral("confirming Hold")));

            QVERIFY(QMetaObject::invokeMethod(confirmButton, "activated"));
            QTRY_COMPARE_WITH_TIMEOUT(vehicle->flightMode(), holdMode, TestTimeout::longMs());

            mavlink_message_t message{};
            QVERIFY2(!mockLink->lastReceivedMavlinkMessage(MAVLINK_MSG_ID_SET_POSITION_TARGET_LOCAL_NED, message),
                     "Hold sent a guided position change");
        });
}
