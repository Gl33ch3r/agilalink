#pragma once

#include "UnitTest.h"

class FlightTimeHistoryTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _endurance();
    void _summarize();
    void _saveAndLoad();
};
