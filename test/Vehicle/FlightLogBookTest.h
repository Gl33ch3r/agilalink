#pragma once

#include "UnitTest.h"

class FlightLogBookTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _thinned();
    void _trackLength();
    void _saveAndLoad();
    void _removeFlight();
    void _finishLogsFlight();
};
