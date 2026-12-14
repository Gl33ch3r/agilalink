#pragma once

#include "UnitTest.h"

class MockLinkFlightSimTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _testMissionTakesOffFliesAndLands();
    void _testDoJumpRepeats();
    void _testGuidedGotoOrbitsTarget();
    void _testRtlReturnsHome();
    void _testManualWithoutStick();
};
