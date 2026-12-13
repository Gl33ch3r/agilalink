#include "JoystickSetupUITest.h"

#include <QtCore/QPointer>
#include <QtCore/QRegularExpression>
#include <QtCore/QScopeGuard>
#include <QtQuick/QQuickItem>
#include <QtTest/QTest>

#include "Fact.h"
#include "JoystickManager.h"
#include "JoystickManagerSettings.h"
#include "MockLink.h"
#include "SDLJoystick.h"
#include "SettingsManager.h"

UT_REGISTER_TEST(JoystickSetupUITest, TestLabel::Integration)

// The page shows the controller with its state and the switch that hands it the vehicle, the stick pads and the
// calibration buttons the controller drives
void JoystickSetupUITest::_pageShowsControllerAndCalibration()
{
    const QString name = QStringLiteral("AgilaLink Test Radio");
    const int instanceId = SDLJoystick::createVirtualJoystick(name, 6, 12, 1);
    QVERIFY(instanceId >= 0);
    const auto destroyJoystick = qScopeGuard([instanceId] { (void) SDLJoystick::destroyVirtualJoystick(instanceId); });

    // SDL reports the new device once its events are pumped; the manager then picks it up on its next scan
    JoystickManager* const manager = JoystickManager::instance();
    const auto rescan = [manager]() {
        SDLJoystick::pumpEvents();
        SDLJoystick::updateJoysticks();
        (void) QMetaObject::invokeMethod(manager, "_checkForAddedOrRemovedJoysticks", Qt::DirectConnection);
    };
    QVERIFY(waitForCondition([&]() { rescan(); return manager->availableJoystickNames().contains(name); }, 5000,
                             QStringLiteral("virtual controller discovered")));

    Fact* const activeName = SettingsManager::instance()->joystickManagerSettings()->activeJoystickName();
    const QVariant savedName = activeName->rawValue();
    const auto restoreName = qScopeGuard([activeName, savedName] { activeName->setRawValue(savedName); });
    activeName->setRawValue(name);
    QTRY_VERIFY_WITH_TIMEOUT(manager->activeJoystick() != nullptr, 5000);

    // An uncalibrated controller leaves a setup step open, which the vehicle announces on connecting
    expectAppMessage(QRegularExpression(QStringLiteral("Configuration tasks remain")));
    runWithMockLink(
        [] { return MockLink::startPX4MockLink(); },
        [&](QPointer<MockLink> /*mockLink*/, Vehicle* /*vehicle*/) {
            QVERIFY2(acceptDialog(5000), "Setup reminder never shown");
            verifyExpectedLogMessage();
            navigateToConfigureView();
            if (QTest::currentTestFailed()) {
                return;
            }
            QVERIFY(clickSidebarButton(QStringLiteral("vehicleConfig_comp_Joystick")));

            QVERIFY2(findVisibleItem(_rootItem, QStringLiteral("joystick_enableSwitch"), 5000), "Enable switch not shown");
            QQuickItem* const calibrate = findVisibleItem(_rootItem, QStringLiteral("joystick_calibrateButton"), 5000);
            QVERIFY2(calibrate, "Calibrate button not shown");
            // The controller drives the button it was given: not yet calibrated, so it offers calibration
            QTRY_COMPARE_WITH_TIMEOUT(calibrate->property("text").toString(), QStringLiteral("Calibrate"), 5000);
            QVERIFY(calibrate->isEnabled());
        });
}
