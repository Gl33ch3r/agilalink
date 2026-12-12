#pragma once

#include "UnitTest.h"

class SplashWindowTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _testPaint();
    void _testFinishWithoutMainWindow();
};
