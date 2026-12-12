#pragma once

#include "BaseClasses/VehicleTestManualConnect.h"

class VehicleBoatTest : public VehicleTestManualConnect
{
    Q_OBJECT

private slots:
    void _boatDetected_data();
    void _boatDetected();
};
