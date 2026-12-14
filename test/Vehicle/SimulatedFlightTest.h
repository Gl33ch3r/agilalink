#pragma once

#include "BaseClasses/VehicleTestManualConnect.h"

/// A MockLink ArduPlane flown by the flight model, end to end through Vehicle
class SimulatedFlightTest : public VehicleTestManualConnect
{
    Q_OBJECT

protected slots:
    void init() override;

private slots:
    void _testTakeoffClimbs();
    void _testReaperReportsFuelTank();
    void _testMissionFliesAndLands();

private:
    void _connect(const QString& airframe, double simulationSpeed = 1.0);
};
