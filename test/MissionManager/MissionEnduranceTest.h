#pragma once

#include "UnitTest.h"

class MissionEnduranceTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _evaluate_data();
    void _evaluate();
    void _windTimeFactor_data();
    void _windTimeFactor();
    void _enduranceFollowsVehicleKind();
};
