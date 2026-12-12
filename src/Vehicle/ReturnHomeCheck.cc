#include "ReturnHomeCheck.h"

#include <QtCore/QTimer>
#include <QtCore/QtMath>

#include "AppSettings.h"
#include "AudioOutput.h"
#include "Fact.h"
#include "FactGroup.h"
#include "MissionEndurance.h"
#include "MissionFlightStatusCalculator.h"
#include "QGCLoggingCategory.h"
#include "QmlObjectListModel.h"
#include "SettingsManager.h"
#include "Vehicle.h"

QGC_LOGGING_CATEGORY(ReturnHomeCheckLog, "Vehicle.ReturnHomeCheck")

namespace {

double factValue(FactGroup* group, const QString& name)
{
    Fact* const fact = group ? group->getFact(name) : nullptr;
    return fact ? fact->rawValue().toDouble() : qQNaN();
}

QString minutesText(double seconds)
{
    return QString::number(qMax(1, qRound(seconds / 60.0)));
}

}  // namespace

ReturnHomeCheck::ReturnHomeCheck(QObject* parent)
    : QObject(parent)
    , _timer(new QTimer(this))
{
    _timer->setInterval(kUpdateMs);
    (void) connect(_timer, &QTimer::timeout, this, &ReturnHomeCheck::_update);
}

double ReturnHomeCheck::timeToHome(double distance, double course, double airspeed, double windSpeed,
                                   double windFromDirection, double altitude, double descentSpeed)
{
    if (qIsNaN(distance) || (airspeed <= 0) || qIsNaN(airspeed)) {
        return qQNaN();
    }
    const double windFactor = MissionFlightStatusCalculator::windTimeFactor(
        airspeed, course, qIsNaN(windSpeed) ? 0.0 : windSpeed, qIsNaN(windFromDirection) ? 0.0 : windFromDirection);
    if (!qIsFinite(windFactor)) {
        return qInf();
    }
    double time = (distance / airspeed) * windFactor;
    if ((descentSpeed > 0) && (altitude > 0)) {
        time += altitude / descentSpeed;
    }
    return time;
}

double ReturnHomeCheck::timeLeft(double batteryPercent, double batteryTimeRemaining, double enduranceTime,
                                 double reservePercent)
{
    if (qIsNaN(batteryPercent) || (batteryPercent <= 0)) {
        return qQNaN();
    }
    const double usablePercent = qMax(0.0, batteryPercent - reservePercent);
    if (batteryTimeRemaining > 0) {
        // The battery's time is to empty: the reserve's share of it is not to be flown
        return batteryTimeRemaining * (usablePercent / batteryPercent);
    }
    if (enduranceTime > 0) {
        return enduranceTime * (usablePercent / 100.0);
    }
    return qQNaN();
}

ReturnHomeCheck::Level ReturnHomeCheck::levelFor(double timeToHome, double timeLeft)
{
    if (qIsNaN(timeToHome) || qIsNaN(timeLeft)) {
        return LevelOk;
    }
    const double spare = timeLeft - timeToHome;
    if (spare < kNowSpareSeconds) {
        return LevelNow;
    }
    if (spare < qMax(kSoonSpareSeconds, timeToHome * kSoonSpareFraction)) {
        return LevelSoon;
    }
    return LevelOk;
}

Vehicle* ReturnHomeCheck::vehicle() const
{
    return _vehicle;
}

void ReturnHomeCheck::setVehicle(Vehicle* vehicle)
{
    if (_vehicle == vehicle) {
        return;
    }
    _vehicle = vehicle;
    _announcedLevel = LevelOk;
    emit vehicleChanged();
    if (_vehicle) {
        _timer->start();
    } else {
        _timer->stop();
    }
    _update();
}

void ReturnHomeCheck::setVehicleKind(const QString& vehicleKind)
{
    if (_vehicleKind == vehicleKind) {
        return;
    }
    _vehicleKind = vehicleKind;
    emit vehicleKindChanged();
    _update();
}

void ReturnHomeCheck::setWindSpeed(double windSpeed)
{
    if ((qIsNaN(_windSpeed) && qIsNaN(windSpeed)) || (_windSpeed == windSpeed)) {
        return;
    }
    _windSpeed = windSpeed;
    emit windChanged();
}

void ReturnHomeCheck::setWindDirection(double windDirection)
{
    if ((qIsNaN(_windDirection) && qIsNaN(windDirection)) || (_windDirection == windDirection)) {
        return;
    }
    _windDirection = windDirection;
    emit windChanged();
}

void ReturnHomeCheck::_update()
{
    bool active = false;
    double toHome = qQNaN();
    double left = qQNaN();

    Vehicle* const vehicle = _vehicle;
    const QGeoCoordinate position = vehicle ? vehicle->coordinate() : QGeoCoordinate();
    const QGeoCoordinate home = vehicle ? vehicle->homePosition() : QGeoCoordinate();
    if (vehicle && vehicle->armed() && position.isValid() && home.isValid()) {
        AppSettings* const appSettings = SettingsManager::instance()->appSettings();
        const bool ground = vehicle->rover() || vehicle->sub();
        const bool hovers = vehicle->multiRotor();

        double airspeed = hovers ? vehicle->defaultHoverSpeed() : vehicle->defaultCruiseSpeed();
        if (qIsNaN(airspeed) || (airspeed <= 0)) {
            airspeed = (hovers ? appSettings->offlineEditingHoverSpeed() : appSettings->offlineEditingCruiseSpeed())
                           ->rawValue().toDouble();
        }

        // The wind the vehicle measures, else the forecast at its place
        double windSpeed = factValue(vehicle->windFactGroup(), QStringLiteral("speed"));
        double windDirection = factValue(vehicle->windFactGroup(), QStringLiteral("direction"));
        if (qIsNaN(windSpeed) || qIsNaN(windDirection)) {
            windSpeed = _windSpeed;
            windDirection = _windDirection;
        }

        // Multirotors and VTOLs come straight down at home; the others descend on the way
        const double descentSpeed = (hovers || vehicle->vtol())
                                        ? appSettings->offlineEditingDescentSpeed()->rawValue().toDouble()
                                        : 0.0;
        const double altitude = vehicle->getFact(QStringLiteral("altitudeRelative"))->rawValue().toDouble();
        toHome = timeToHome(position.distanceTo(home), position.azimuthTo(home), airspeed, ground ? 0.0 : windSpeed,
                            windDirection, altitude, descentSpeed);

        FactGroup* const battery = vehicle->batteries()->count() > 0
                                       ? vehicle->batteries()->value<FactGroup*>(0)
                                       : nullptr;
        left = timeLeft(factValue(battery, QStringLiteral("percentRemaining")),
                        factValue(battery, QStringLiteral("timeRemaining")),
                        MissionEndurance::enduranceFact(_vehicleKind)->rawValue().toDouble() * 60.0,
                        appSettings->batteryPercentRemainingAnnounce()->rawValue().toDouble());
        active = !qIsNaN(toHome) && !qIsNaN(left);
    } else if (vehicle && !vehicle->armed()) {
        _announcedLevel = LevelOk;
    }

    _active = active;
    _timeToHome = toHome;
    _timeLeft = left;
    _level = active ? levelFor(toHome, left) : LevelOk;
    emit updated();

    if (_level > _announcedLevel) {
        _announce(_level);
    }
}

void ReturnHomeCheck::_announce(Level level)
{
    _announcedLevel = level;
    QString text;
    if (!qIsFinite(_timeToHome)) {
        text = tr("Return home now: the wind is too strong to make it home");
    } else if (level == LevelNow) {
        text = tr("Return home now: home is %1 minutes away and the battery has %2 minutes left")
                   .arg(minutesText(_timeToHome), minutesText(_timeLeft));
    } else {
        text = tr("Return home soon: home is %1 minutes away and the battery has %2 minutes left")
                   .arg(minutesText(_timeToHome), minutesText(_timeLeft));
    }
    qCDebug(ReturnHomeCheckLog) << text;
    AudioOutput::instance()->say(text.toLower());
}
