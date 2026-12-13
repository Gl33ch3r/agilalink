#pragma once

#include "VehicleConfigUITestBase.h"

/// UI tests for the Joystick setup page with a virtual SDL controller and a PX4 MockLink vehicle
class JoystickSetupUITest : public VehicleConfigUITestBase
{
    Q_OBJECT

private slots:
    void _pageShowsControllerAndCalibration();
};
