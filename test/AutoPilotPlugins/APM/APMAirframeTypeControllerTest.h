#pragma once

#include "UnitTest.h"

class APMAirframeTypeControllerTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _detectPlaneTypes();
    void _detectCopterAndBoat();
    void _conventionalToVTail();
    void _planeToVtolDelta();
    void _vtolToPlaneDropsLiftMotors();
    void _morePlaneTypes();
    void _moreVtolTypes();
    void _copterFrameChanges();
    void _otherFirmwareHasNoChanges();
};
