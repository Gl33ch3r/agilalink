#include "WeatherForecastTest.h"

#include <QtCore/QUrlQuery>

#include "WeatherForecast.h"

namespace {

QList<WeatherForecast::Hour> hoursOk(const QList<bool>& ok)
{
    QList<WeatherForecast::Hour> hours;
    for (const bool good : ok) {
        WeatherForecast::Hour hour;
        hour.ok = good;
        hours.append(hour);
    }
    return hours;
}

}  // namespace

void WeatherForecastTest::_requestUrl()
{
    const QUrlQuery query(WeatherForecast::requestUrl(QGeoCoordinate(14.5508, 121.0509)));
    QCOMPARE(query.queryItemValue(QStringLiteral("latitude")), QStringLiteral("14.5508"));
    QCOMPARE(query.queryItemValue(QStringLiteral("forecast_hours")), QString::number(WeatherForecast::kHours));
    QCOMPARE(query.queryItemValue(QStringLiteral("wind_speed_unit")), QStringLiteral("ms"));
    QCOMPARE(query.queryItemValue(QStringLiteral("timezone")), QStringLiteral("auto"));
    QVERIFY(query.queryItemValue(QStringLiteral("hourly")).contains(QStringLiteral("wind_gusts_10m")));
}

void WeatherForecastTest::_parseReply()
{
    const QByteArray reply = R"({"latitude":14.55,"longitude":121.05,"timezone":"Asia/Manila",
        "hourly":{"time":["2026-12-13T09:00","2026-12-13T10:00","2026-12-13T11:00"],
                  "wind_speed_10m":[3.1,7.4,null],"wind_gusts_10m":[5.0,null,6.0],
                  "precipitation":[0.0,1.6,0.0],"weather_code":[1,61,95]}})";
    const std::optional<QList<WeatherForecast::Hour>> hours = WeatherForecast::parseReply(reply);
    QVERIFY(hours.has_value());
    // The hour without a wind is left out
    QCOMPARE(hours->count(), 2);
    QCOMPARE(hours->at(0).time, QDateTime(QDate(2026, 12, 13), QTime(9, 0)));
    QCOMPARE(hours->at(0).windSpeed, 3.1);
    QCOMPARE(hours->at(0).windGusts, 5.0);
    QCOMPARE(hours->at(1).windGusts, 7.4);
    QCOMPARE(hours->at(1).precipitation, 1.6);
    QCOMPARE(hours->at(1).weatherCode, 61);
}

void WeatherForecastTest::_parseReplyWithoutHours()
{
    QVERIFY(!WeatherForecast::parseReply(QByteArray()).has_value());
    QVERIFY(!WeatherForecast::parseReply(QByteArray(R"({"error":true,"reason":"bad"})")).has_value());
    QVERIFY(!WeatherForecast::parseReply(QByteArray(R"({"hourly":{"time":[],"wind_speed_10m":[]}})")).has_value());
}

void WeatherForecastTest::_isGoodHour()
{
    WeatherForecast::Hour hour;
    hour.windSpeed = 8;
    hour.windGusts = 14;
    QVERIFY(WeatherForecast::isGoodHour(hour, 10));
    QVERIFY(!WeatherForecast::isGoodHour(hour, 7));
    hour.windGusts = 16;
    QVERIFY(!WeatherForecast::isGoodHour(hour, 10));
    hour.windGusts = 14;
    hour.precipitation = 1.2;
    QVERIFY(!WeatherForecast::isGoodHour(hour, 10));
    hour.precipitation = 0;
    hour.weatherCode = 96;
    QVERIFY(!WeatherForecast::isGoodHour(hour, 10));
}

void WeatherForecastTest::_firstWindow()
{
    using Window = std::pair<int, int>;
    QCOMPARE(WeatherForecast::firstWindow(hoursOk({true, true, false, true})), Window(0, 2));
    QCOMPARE(WeatherForecast::firstWindow(hoursOk({false, false, true, true})), Window(2, 4));
    QCOMPARE(WeatherForecast::firstWindow(hoursOk({false, false})), Window(-1, -1));
    QCOMPARE(WeatherForecast::firstWindow({}), Window(-1, -1));
}

UT_REGISTER_TEST(WeatherForecastTest, TestLabel::Unit, TestLabel::Utilities)
