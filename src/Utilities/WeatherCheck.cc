#include "WeatherCheck.h"

#include <QtCore/QCoreApplication>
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

QGC_LOGGING_CATEGORY(WeatherCheckLog, "Utilities.WeatherCheck")

namespace {

constexpr int kWeatherTimeoutMs = 20000;

}  // namespace

WeatherCheck::WeatherCheck(QObject* parent, QNetworkAccessManager* networkManager)
    : QObject(parent)
    , _networkManager(networkManager ? networkManager : new QNetworkAccessManager(this))
    , _timer(new QTimer(this))
{
    _timer->setSingleShot(true);
    (void) connect(_timer, &QTimer::timeout, this, &WeatherCheck::_fetch);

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

WeatherCheck::~WeatherCheck()
{
    _cancel();
}

QUrl WeatherCheck::requestUrl(const QGeoCoordinate& coordinate)
{
    QUrl url(QStringLiteral("https://api.open-meteo.com/v1/forecast"));
    QUrlQuery query;
    query.addQueryItem(QStringLiteral("latitude"), QString::number(coordinate.latitude(), 'f', 4));
    query.addQueryItem(QStringLiteral("longitude"), QString::number(coordinate.longitude(), 'f', 4));
    query.addQueryItem(QStringLiteral("current"),
                       QStringLiteral("temperature_2m,precipitation,weather_code,wind_speed_10m,wind_direction_10m,"
                                      "wind_gusts_10m"));
    query.addQueryItem(QStringLiteral("wind_speed_unit"), QStringLiteral("ms"));
    url.setQuery(query);
    return url;
}

std::optional<WeatherCheck::Conditions> WeatherCheck::parseReply(const QByteArray& reply)
{
    const QJsonObject current = QJsonDocument::fromJson(reply).object().value(QStringLiteral("current")).toObject();
    const QJsonValue windSpeed = current.value(QStringLiteral("wind_speed_10m"));
    if (!windSpeed.isDouble()) {
        return std::nullopt;
    }

    Conditions conditions;
    conditions.windSpeed = windSpeed.toDouble();
    conditions.windGusts = current.value(QStringLiteral("wind_gusts_10m")).toDouble(conditions.windSpeed);
    conditions.windDirection = current.value(QStringLiteral("wind_direction_10m")).toDouble();
    conditions.precipitation = current.value(QStringLiteral("precipitation")).toDouble();
    conditions.temperature = current.value(QStringLiteral("temperature_2m")).toDouble(qQNaN());
    conditions.weatherCode = current.value(QStringLiteral("weather_code")).toInt();
    return conditions;
}

WeatherCheck::Verdict WeatherCheck::evaluate(const Conditions& conditions, double windLimit)
{
    Verdict verdict;
    verdict.windOk = conditions.windSpeed <= windLimit;
    verdict.gustsOk = conditions.windGusts <= (windLimit * kGustFactor);
    verdict.rainOk = (conditions.precipitation < kRainMm) && !isThunderstorm(conditions.weatherCode);
    return verdict;
}

QString WeatherCheck::describe(int weatherCode)
{
    // WMO weather interpretation codes, as Open-Meteo documents them
    if (weatherCode == 0) {
        return tr("Clear");
    }
    if (weatherCode <= 2) {
        return tr("Partly cloudy");
    }
    if (weatherCode == 3) {
        return tr("Overcast");
    }
    if ((weatherCode == 45) || (weatherCode == 48)) {
        return tr("Fog");
    }
    if ((weatherCode >= 51) && (weatherCode <= 57)) {
        return tr("Drizzle");
    }
    if ((weatherCode >= 61) && (weatherCode <= 67)) {
        return tr("Rain");
    }
    if ((weatherCode >= 71) && (weatherCode <= 77)) {
        return tr("Snow");
    }
    if ((weatherCode >= 80) && (weatherCode <= 82)) {
        return tr("Rain showers");
    }
    if ((weatherCode == 85) || (weatherCode == 86)) {
        return tr("Snow showers");
    }
    if (isThunderstorm(weatherCode)) {
        return tr("Thunderstorm");
    }
    return QString();
}

bool WeatherCheck::isStale(const QDateTime& updated, const QGeoCoordinate& from, const QDateTime& now,
                           const QGeoCoordinate& here)
{
    if (!updated.isValid() || (updated.msecsTo(now) > kMaxAgeMs)) {
        return true;
    }
    return from.isValid() && here.isValid() && (from.distanceTo(here) > kRefetchMeters);
}

void WeatherCheck::refresh()
{
    _fetchedCoordinate = QGeoCoordinate();
    _fetch();
}

void WeatherCheck::setCoordinate(const QGeoCoordinate& coordinate)
{
    if (_coordinate == coordinate) {
        return;
    }
    _coordinate = coordinate;
    emit coordinateChanged();

    const bool moved = !_fetchedCoordinate.isValid() || (_fetchedCoordinate.distanceTo(_coordinate) > kRefetchMeters);
    if (_coordinate.isValid() && moved) {
        _fetch();
    }
}

void WeatherCheck::setVehicleKind(const QString& vehicleKind)
{
    if (_vehicleKind == vehicleKind) {
        return;
    }
    _vehicleKind = vehicleKind;
    emit vehicleKindChanged();
    _watchWindLimit();
}

bool WeatherCheck::enabled() const
{
    return SettingsManager::instance()->flyViewSettings()->weatherCheck()->rawValue().toBool();
}

double WeatherCheck::windLimit() const
{
    return _windLimitFact()->rawValue().toDouble();
}

Fact* WeatherCheck::_windLimitFact() const
{
    return windLimitFact(_vehicleKind);
}

Fact* WeatherCheck::windLimitFact(const QString& vehicleKind)
{
    FlyViewSettings* const settings = SettingsManager::instance()->flyViewSettings();
    if (vehicleKind == QStringLiteral("multiRotor")) {
        return settings->windLimitMultiRotor();
    }
    if (vehicleKind == QStringLiteral("fixedWing")) {
        return settings->windLimitFixedWing();
    }
    if (vehicleKind == QStringLiteral("vtol")) {
        return settings->windLimitVtol();
    }
    if (vehicleKind == QStringLiteral("rover")) {
        return settings->windLimitRover();
    }
    if (vehicleKind == QStringLiteral("boat")) {
        return settings->windLimitBoat();
    }
    return settings->windLimitOther();
}

void WeatherCheck::_watchWindLimit()
{
    if (_watchedLimit) {
        _watchedLimit->disconnect(this);
    }
    _watchedLimit = _windLimitFact();
    (void) connect(_watchedLimit, &Fact::rawValueChanged, this, [this]() {
        emit windLimitChanged();
        _updateVerdict();
    });
    emit windLimitChanged();
    _updateVerdict();
}

void WeatherCheck::_fetch()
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
    request.setTransferTimeout(kWeatherTimeoutMs);

    qCDebug(WeatherCheckLog) << "Asking for the weather at" << _coordinate;
    QNetworkReply* const reply = _networkManager->get(request);
    _reply = reply;
    (void) connect(reply, &QNetworkReply::finished, this, [this, reply]() { _replyFinished(reply); });
    emit loadingChanged();
}

void WeatherCheck::_replyFinished(QNetworkReply* reply)
{
    reply->deleteLater();
    if (_reply != reply) {
        return;
    }
    _reply.clear();
    emit loadingChanged();

    std::optional<Conditions> conditions;
    if (reply->error() == QNetworkReply::NoError) {
        conditions = parseReply(reply->readAll());
        if (!conditions) {
            _setErrorString(tr("The weather service sent no current weather"));
        }
    } else {
        _setErrorString(reply->errorString());
    }

    if (!conditions) {
        qCWarning(WeatherCheckLog) << "No weather:" << _errorString;
        // Held conditions stay while they are recent and from near here; asked again after a pause
        if (_conditions && isStale(_updated, _conditionsCoordinate, QDateTime::currentDateTime(), _coordinate)) {
            _conditions.reset();
            emit conditionsChanged();
            _updateVerdict();
        }
        _timer->start(kRetryMs);
        return;
    }

    _setErrorString(QString());
    _conditions = conditions;
    _conditionsCoordinate = _fetchedCoordinate;
    _updated = QDateTime::currentDateTime();
    qCDebug(WeatherCheckLog) << "wind:" << _conditions->windSpeed
                             << "gusts:" << _conditions->windGusts
                             << "precipitation:" << _conditions->precipitation
                             << "code:" << _conditions->weatherCode;
    emit conditionsChanged();
    _updateVerdict();
    _timer->start(kRefreshMs);
}

void WeatherCheck::_cancel()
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

void WeatherCheck::_updateVerdict()
{
    // passed() also follows valid(), so this is told even when the verdict is the same
    _verdict = _conditions ? evaluate(*_conditions, windLimit()) : Verdict();
    emit verdictChanged();
}

void WeatherCheck::_setErrorString(const QString& errorString)
{
    if (_errorString == errorString) {
        return;
    }
    _errorString = errorString;
    emit errorStringChanged();
}
