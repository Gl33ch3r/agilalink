#pragma once

#include "UnitTest.h"

class AISVesselManagerTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _decode();
    void _decodeMissing();
    void _closestApproach_data();
    void _closestApproach();
    void _isAlert();
    void _vesselUpdateKeepsStaticData();
    void _texts();
};
