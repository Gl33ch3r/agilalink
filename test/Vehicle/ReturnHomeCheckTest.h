#pragma once

#include "UnitTest.h"

class ReturnHomeCheckTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _timeToHome();
    void _timeLeft();
    void _levelFor_data();
    void _levelFor();
};
