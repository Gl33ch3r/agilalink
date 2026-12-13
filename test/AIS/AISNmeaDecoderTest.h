#pragma once

#include "UnitTest.h"

class AISNmeaDecoderTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _positionReportClassA();
    void _positionReportClassB();
    void _staticDataInTwoParts();
    void _rejected();
    void _takeLines();
    void _staticDataReachesKnownVessel();
};
