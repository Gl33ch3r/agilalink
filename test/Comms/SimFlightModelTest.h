#pragma once

#include "UnitTest.h"

class SimFlightModelTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _testTakeoffRollsThenClimbs();
    void _testCoordinatedTurnRate();
    void _testOrbitHoldsRadius();
    void _testFlyToWithCrosswind();
    void _testClimbStopsAtCeiling();
    void _testNeverSlowerThanStall();
    void _testLandsAndStops();
    void _testEnergyRunsDown();
    void _testAirframesLoad();
    void _testCatapultLaunch();
    void _testReaperNeedsRoomToFly();
};
