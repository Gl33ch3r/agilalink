#include "MissionEndurance.h"

#include <QtCore/QtMath>

#include "AppSettings.h"
#include "Fact.h"
#include "PlanViewSettings.h"
#include "SettingsManager.h"

MissionEndurance::MissionEndurance(QObject* parent)
    : QObject(parent)
{
    (void) connect(SettingsManager::instance()->appSettings()->batteryPercentRemainingAnnounce(), &Fact::rawValueChanged,
                   this, &MissionEndurance::_update);
    _watchEndurance();
}

MissionEndurance::Result MissionEndurance::evaluate(double missionTime, double enduranceTime, double batteryPercent,
                                                    double reservePercent)
{
    Result result;
    const double usableFraction = (100.0 - reservePercent) / 100.0;
    const double startFraction = qIsNaN(batteryPercent) ? usableFraction : (batteryPercent - reservePercent) / 100.0;
    const double usableTime = enduranceTime * usableFraction;
    result.availableTime = qMax(0.0, enduranceTime * startFraction);
    if (!qIsFinite(missionTime) || (usableTime <= 0)) {
        return result;
    }

    result.passed = missionTime <= result.availableTime;
    if (missionTime <= 0) {
        return result;
    }
    if (result.passed) {
        result.batteriesNeeded = 1;
    } else {
        // The first battery takes what it has left, each one swapped in is used down to the reserve
        result.batteriesNeeded = 1 + qCeil((missionTime - result.availableTime) / usableTime);
    }
    return result;
}

void MissionEndurance::setMissionTime(double missionTime)
{
    if (_missionTime == missionTime) {
        return;
    }
    _missionTime = missionTime;
    emit missionTimeChanged();
    _update();
}

void MissionEndurance::setVehicleKind(const QString& vehicleKind)
{
    if (_vehicleKind == vehicleKind) {
        return;
    }
    _vehicleKind = vehicleKind;
    emit vehicleKindChanged();
    _watchEndurance();
}

void MissionEndurance::setBatteryPercent(double batteryPercent)
{
    if ((qIsNaN(_batteryPercent) && qIsNaN(batteryPercent)) || (_batteryPercent == batteryPercent)) {
        return;
    }
    _batteryPercent = batteryPercent;
    emit batteryPercentChanged();
    _update();
}

double MissionEndurance::enduranceTime() const
{
    return _enduranceFact()->rawValue().toDouble() * 60.0;
}

double MissionEndurance::reservePercent() const
{
    return SettingsManager::instance()->appSettings()->batteryPercentRemainingAnnounce()->rawValue().toDouble();
}

Fact* MissionEndurance::_enduranceFact() const
{
    return enduranceFact(_vehicleKind);
}

Fact* MissionEndurance::enduranceFact(const QString& vehicleKind)
{
    PlanViewSettings* const settings = SettingsManager::instance()->planViewSettings();
    if (vehicleKind == QStringLiteral("multiRotor")) {
        return settings->enduranceMultiRotor();
    }
    if (vehicleKind == QStringLiteral("fixedWing")) {
        return settings->enduranceFixedWing();
    }
    if (vehicleKind == QStringLiteral("vtol")) {
        return settings->enduranceVtol();
    }
    if (vehicleKind == QStringLiteral("rover")) {
        return settings->enduranceRover();
    }
    if (vehicleKind == QStringLiteral("boat")) {
        return settings->enduranceBoat();
    }
    return settings->enduranceOther();
}

void MissionEndurance::_watchEndurance()
{
    if (_watchedEndurance) {
        _watchedEndurance->disconnect(this);
    }
    _watchedEndurance = _enduranceFact();
    (void) connect(_watchedEndurance, &Fact::rawValueChanged, this, &MissionEndurance::_update);
    _update();
}

void MissionEndurance::_update()
{
    _result = evaluate(_missionTime, enduranceTime(), _batteryPercent, reservePercent());
    emit resultChanged();
}
