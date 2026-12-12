#pragma once

#include "UnitTest.h"

class WeatherForecastTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _requestUrl();
    void _parseReply();
    void _parseReplyWithoutHours();
    void _isGoodHour();
    void _firstWindow();
};
