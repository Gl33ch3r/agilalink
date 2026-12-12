#include "WeatherCheckTest.h"

#include <QtCore/QUrlQuery>
#include <QtTest/QSignalSpy>

#include "Fact.h"
#include "FlyViewSettings.h"
#include "SettingsManager.h"
#include "WeatherCheck.h"

void WeatherCheckTest::_requestUrl()
{
    const QUrl url = WeatherCheck::requestUrl(QGeoCoordinate(14.5508, 121.0509));
    QCOMPARE(url.host(), QStringLiteral("api.open-meteo.com"));
    const QUrlQuery query(url);
    QCOMPARE(query.queryItemValue(QStringLiteral("latitude")), QStringLiteral("14.5508"));
    QCOMPARE(query.queryItemValue(QStringLiteral("longitude")), QStringLiteral("121.0509"));
    QCOMPARE(query.queryItemValue(QStringLiteral("wind_speed_unit")), QStringLiteral("ms"));
    QVERIFY(query.queryItemValue(QStringLiteral("current")).contains(QStringLiteral("wind_gusts_10m")));
}

void WeatherCheckTest::_parseReply()
{
    const QByteArray reply = R"({"latitude":14.55,"longitude":121.05,
        "current":{"time":"2026-12-12T09:00","interval":900,"temperature_2m":29.4,"precipitation":0.2,
                   "weather_code":80,"wind_speed_10m":6.3,"wind_direction_10m":45,"wind_gusts_10m":11.8}})";
    const std::optional<WeatherCheck::Conditions> conditions = WeatherCheck::parseReply(reply);
    QVERIFY(conditions.has_value());
    QCOMPARE(conditions->windSpeed, 6.3);
    QCOMPARE(conditions->windGusts, 11.8);
    QCOMPARE(conditions->windDirection, 45.0);
    QCOMPARE(conditions->precipitation, 0.2);
    QCOMPARE(conditions->temperature, 29.4);
    QCOMPARE(conditions->weatherCode, 80);
    QCOMPARE(WeatherCheck::describe(conditions->weatherCode), QStringLiteral("Rain showers"));
}

void WeatherCheckTest::_parseReplyWithoutCurrent()
{
    QVERIFY(!WeatherCheck::parseReply(QByteArray()).has_value());
    QVERIFY(!WeatherCheck::parseReply(R"({"error":true,"reason":"Latitude must be in range"})").has_value());
    QVERIFY(!WeatherCheck::parseReply(R"({"current":{"temperature_2m":20}})").has_value());
}

void WeatherCheckTest::_evaluate()
{
    WeatherCheck::Conditions calm;
    calm.windSpeed = 4;
    calm.windGusts = 7;
    QVERIFY(WeatherCheck::evaluate(calm, 8).passed());

    WeatherCheck::Conditions windy = calm;
    windy.windSpeed = 9;
    const WeatherCheck::Verdict windyVerdict = WeatherCheck::evaluate(windy, 8);
    QVERIFY(!windyVerdict.windOk);
    QVERIFY(windyVerdict.gustsOk);

    // Gusts may reach one and a half times the limit
    WeatherCheck::Conditions gusty = calm;
    gusty.windGusts = 12;
    QVERIFY(WeatherCheck::evaluate(gusty, 8).gustsOk);
    gusty.windGusts = 12.1;
    QVERIFY(!WeatherCheck::evaluate(gusty, 8).gustsOk);

    WeatherCheck::Conditions rain = calm;
    rain.precipitation = WeatherCheck::kRainMm;
    QVERIFY(!WeatherCheck::evaluate(rain, 8).rainOk);

    WeatherCheck::Conditions thunder = calm;
    thunder.weatherCode = 95;
    QVERIFY(!WeatherCheck::evaluate(thunder, 8).rainOk);
}

void WeatherCheckTest::_isStale()
{
    const QDateTime fetched(QDate(2026, 12, 12), QTime(8, 0));
    const QGeoCoordinate site(14.5995, 120.9842);

    QVERIFY(!WeatherCheck::isStale(fetched, site, fetched.addSecs(10 * 60), site));
    // Too old
    QVERIFY(WeatherCheck::isStale(fetched, site, fetched.addSecs(31 * 60), site));
    // Too far from where it was fetched
    QVERIFY(!WeatherCheck::isStale(fetched, site, fetched, site.atDistanceAndAzimuth(1500, 90)));
    QVERIFY(WeatherCheck::isStale(fetched, site, fetched, site.atDistanceAndAzimuth(2500, 90)));
    // Never fetched
    QVERIFY(WeatherCheck::isStale(QDateTime(), site, fetched, site));
}

void WeatherCheckTest::_windLimitFollowsVehicleKind()
{
    FlyViewSettings* const settings = SettingsManager::instance()->flyViewSettings();
    const QVariant wasEnabled = settings->weatherCheck()->rawValue();
    settings->weatherCheck()->setRawValue(false);  // no requests from this test

    WeatherCheck check;
    check.setVehicleKind(QStringLiteral("boat"));
    QCOMPARE(check.windLimit(), settings->windLimitBoat()->rawValue().toDouble());
    check.setVehicleKind(QStringLiteral("multiRotor"));
    QCOMPARE(check.windLimit(), settings->windLimitMultiRotor()->rawValue().toDouble());
    check.setVehicleKind(QStringLiteral("sub"));
    QCOMPARE(check.windLimit(), settings->windLimitOther()->rawValue().toDouble());

    QSignalSpy limitSpy(&check, &WeatherCheck::windLimitChanged);
    const QVariant previous = settings->windLimitOther()->rawValue();
    settings->windLimitOther()->setRawValue(previous.toDouble() + 1);
    QCOMPARE(limitSpy.count(), 1);
    QCOMPARE(check.windLimit(), previous.toDouble() + 1);
    settings->windLimitOther()->setRawValue(previous);

    QVERIFY(!check.valid());
    QVERIFY(!check.passed());
    QVERIFY(!check.loading());
    settings->weatherCheck()->setRawValue(wasEnabled);
}

UT_REGISTER_TEST(WeatherCheckTest, TestLabel::Unit, TestLabel::Utilities)
