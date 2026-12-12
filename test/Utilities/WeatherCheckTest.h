#pragma once

#include "UnitTest.h"

class WeatherCheckTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _requestUrl();
    void _parseReply();
    void _parseReplyWithoutCurrent();
    void _evaluate();
    void _isStale();
    void _windLimitFollowsVehicleKind();
};
