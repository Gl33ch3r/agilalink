#include "WeatherForecast.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QTimer>
#include <QtCore/QUrlQuery>
#include <QtNetwork/QNetworkAccessManager>
#include <QtNetwork/QNetworkReply>
#include <QtNetwork/QNetworkRequest>

#include "AppMessages.h"
#include "Fact.h"
#include "FlyViewSettings.h"
#include "QGCLoggingCategory.h"
#include "SettingsManager.h"
#include "WeatherCheck.h"

QGC_LOGGING_CATEGORY(WeatherForecastLog, "Utilities.WeatherForecast")

namespace {

constexpr int kTimeoutMs = 20000;

}  // namespace

WeatherForecast::WeatherForecast(QObject* parent, QNetworkAccessManager* networkManager)
    : QObject(parent)
    , _networkManager(networkManager ? networkManager : new QNetworkAccessManager(this))
    , _timer(new QTimer(this))
{
    _timer->setSingleShot(true);
    (void) connect(_timer, &QTimer::timeout, this, &WeatherForecast::_fetch);

    Fact* const enabledFact = SettingsManager::instance()->flyViewSettings()->weatherCheck();
    (void) connect(enabledFact, &Fact::rawValueChanged, this, [this]() {
        emit enabledChanged();
        if (enabled()) {
            refresh();
        } else {
            _cancel();
            _timer->stop();
        }
    });
    _watchWindLimit();
}

WeatherForecast::~WeatherForecast()
{
    _cancel();
}

QUrl WeatherForecast::requestUrl(const QGeoCoordinate& coordinate)
{
    QUrl url(QStringLiteral("https://api.open-meteo.com/v1/forecast"));
    QUrlQuery query;
    query.addQueryItem(QStringLiteral("latitude"), QString::number(coordinate.latitude(), 'f', 4));
    query.addQueryItem(QStringLiteral("longitude"), QString::number(coordinate.longitude(), 'f', 4));
    query.addQueryItem(QStringLiteral("hourly"),
                       QStringLiteral("wind_speed_10m,wind_gusts_10m,precipitation,weather_code"));
    query.addQueryItem(QStringLiteral("forecast_hours"), QString::number(kHours));
    query.addQueryItem(QStringLiteral("wind_speed_unit"), QStringLiteral("ms"));
    // Times at the place itself, as its pilots read a clock
    query.addQueryItem(QStringLiteral("timezone"), QStringLiteral("auto"));
    url.setQuery(query);
    return url;
}

std::optional<QList<WeatherForecast::Hour>> WeatherForecast::parseReply(const QByteArray& reply)
{
    const QJsonObject hourly = QJsonDocument::fromJson(reply).object().value(QStringLiteral("hourly")).toObject();
    const QJsonArray times = hourly.value(QStringLiteral("time")).toArray();
    const QJsonArray windSpeeds = hourly.value(QStringLiteral("wind_speed_10m")).toArray();
    const QJsonArray windGusts = hourly.value(QStringLiteral("wind_gusts_10m")).toArray();
    const QJsonArray precipitation = hourly.value(QStringLiteral("precipitation")).toArray();
    const QJsonArray weatherCodes = hourly.value(QStringLiteral("weather_code")).toArray();
    if (times.isEmpty() || (windSpeeds.count() != times.count())) {
        return std::nullopt;
    }

    QList<Hour> hours;
    for (qsizetype i = 0; i < times.count(); i++) {
        Hour hour;
        hour.time = QDateTime::fromString(times[i].toString(), Qt::ISODate);
        hour.windSpeed = windSpeeds[i].toDouble(qQNaN());
        // A missing gust is taken as no stronger than the wind
        hour.windGusts = windGusts.at(i).toDouble(hour.windSpeed);
        hour.precipitation = precipitation.at(i).toDouble(0);
        hour.weatherCode = weatherCodes.at(i).toInt(0);
        if (!hour.time.isValid() || qIsNaN(hour.windSpeed)) {
            continue;
        }
        hours.append(hour);
    }
    if (hours.isEmpty()) {
        return std::nullopt;
    }
    return hours;
}

bool WeatherForecast::isGoodHour(const Hour& hour, double windLimit)
{
    return (hour.windSpeed <= windLimit) && (hour.windGusts <= (windLimit * WeatherCheck::kGustFactor))
           && (hour.precipitation < kRainMmPerHour) && !WeatherCheck::isThunderstorm(hour.weatherCode);
}

std::pair<int, int> WeatherForecast::firstWindow(const QList<Hour>& hours)
{
    int start = -1;
    for (int i = 0; i < hours.count(); i++) {
        if (hours[i].ok && (start < 0)) {
            start = i;
        } else if (!hours[i].ok && (start >= 0)) {
            return {start, i};
        }
    }
    return (start < 0) ? std::pair<int, int>{-1, -1} : std::pair<int, int>{start, static_cast<int>(hours.count())};
}

void WeatherForecast::refresh()
{
    _fetch();
}

void WeatherForecast::setCoordinate(const QGeoCoordinate& coordinate)
{
    if (_coordinate == coordinate) {
        return;
    }
    _coordinate = coordinate;
    emit coordinateChanged();

    // The forecast of a place holds a few kilometers around it
    if (!_fetchedCoordinate.isValid() || !coordinate.isValid()
        || (_fetchedCoordinate.distanceTo(coordinate) > WeatherCheck::kRefetchMeters)) {
        _fetch();
    }
}

void WeatherForecast::setVehicleKind(const QString& vehicleKind)
{
    if (_vehicleKind == vehicleKind) {
        return;
    }
    _vehicleKind = vehicleKind;
    emit vehicleKindChanged();
    _watchWindLimit();
}

bool WeatherForecast::enabled() const
{
    return SettingsManager::instance()->flyViewSettings()->weatherCheck()->rawValue().toBool();
}

void WeatherForecast::_watchWindLimit()
{
    if (_watchedLimit) {
        _watchedLimit->disconnect(this);
    }
    _watchedLimit = WeatherCheck::windLimitFact(_vehicleKind);
    (void) connect(_watchedLimit, &Fact::rawValueChanged, this, &WeatherForecast::_updateHours);
    _updateHours();
}

void WeatherForecast::_fetch()
{
    _timer->stop();
    // Unit tests stay off the network, and a request in flight would outlive their fixtures
    if (!enabled() || !_coordinate.isValid() || QGC::runningUnitTests()) {
        return;
    }

    _cancel();
    _fetchedCoordinate = _coordinate;

    QNetworkRequest request(requestUrl(_coordinate));
    request.setHeader(QNetworkRequest::UserAgentHeader,
                      QStringLiteral("%1/%2").arg(QCoreApplication::applicationName(),
                                                  QCoreApplication::applicationVersion()));
    request.setTransferTimeout(kTimeoutMs);

    qCDebug(WeatherForecastLog) << "Asking for the forecast at" << _coordinate;
    QNetworkReply* const reply = _networkManager->get(request);
    _reply = reply;
    (void) connect(reply, &QNetworkReply::finished, this, [this, reply]() { _replyFinished(reply); });
    emit loadingChanged();
}

void WeatherForecast::_replyFinished(QNetworkReply* reply)
{
    reply->deleteLater();
    if (_reply != reply) {
        return;
    }
    _reply.clear();
    emit loadingChanged();

    std::optional<QList<Hour>> hours;
    if (reply->error() == QNetworkReply::NoError) {
        hours = parseReply(reply->readAll());
        if (!hours) {
            _setErrorString(tr("The weather service sent no forecast"));
        }
    } else {
        _setErrorString(reply->errorString());
    }

    if (!hours) {
        qCWarning(WeatherForecastLog) << "No forecast:" << _errorString;
        _timer->start(kRetryMs);
        return;
    }

    _setErrorString(QString());
    _hours = *hours;
    _updateHours();
    _timer->start(kRefreshMs);
}

void WeatherForecast::_cancel()
{
    if (!_reply) {
        return;
    }
    QNetworkReply* const reply = _reply;
    _reply.clear();
    reply->disconnect(this);
    reply->abort();
    reply->deleteLater();
    emit loadingChanged();
}

void WeatherForecast::_updateHours()
{
    const double windLimit = _watchedLimit ? _watchedLimit->rawValue().toDouble() : 0.0;
    QVariantList list;
    for (Hour& hour : _hours) {
        hour.ok = isGoodHour(hour, windLimit);
        list.append(QVariantMap{
            {QStringLiteral("time"), hour.time},
            {QStringLiteral("windSpeed"), hour.windSpeed},
            {QStringLiteral("windGusts"), hour.windGusts},
            {QStringLiteral("precipitation"), hour.precipitation},
            {QStringLiteral("weatherCode"), hour.weatherCode},
            {QStringLiteral("ok"), hour.ok},
        });
    }
    _hoursList = list;
    _window = firstWindow(_hours);
    emit hoursChanged();
}

void WeatherForecast::_setErrorString(const QString& errorString)
{
    if (_errorString == errorString) {
        return;
    }
    _errorString = errorString;
    emit errorStringChanged();
}
