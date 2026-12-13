#pragma once

#include <QtQmlIntegration/QtQmlIntegration>

#include "SettingsGroup.h"

class FlyViewSettings : public SettingsGroup
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("")
public:
    FlyViewSettings(QObject* parent = nullptr);

    DEFINE_SETTING_NAME_GROUP()

    DEFINE_SETTINGFACT(geoMapDebugUI)
    DEFINE_SETTINGFACT(geoMapCameraMode)
    DEFINE_SETTINGFACT(geoMapCameraTilt)
    DEFINE_SETTINGFACT(guidedMinimumAltitude)
    DEFINE_SETTINGFACT(guidedMaximumAltitude)
    DEFINE_SETTINGFACT(showLogReplayStatusBar)
    DEFINE_SETTINGFACT(showAdditionalIndicatorsCompass)
    DEFINE_SETTINGFACT(lockNoseUpCompass)
    DEFINE_SETTINGFACT(maxGoToLocationDistance)
    DEFINE_SETTINGFACT(forwardFlightGoToLocationLoiterRad)
    DEFINE_SETTINGFACT(goToLocationRequiresConfirmInGuided)
    DEFINE_SETTINGFACT(keepMapCenteredOnVehicle)
    DEFINE_SETTINGFACT(showSimpleCameraControl)
    DEFINE_SETTINGFACT(showObstacleDistanceOverlay)
    DEFINE_SETTINGFACT(updateHomePosition)
    DEFINE_SETTINGFACT(instrumentQmlFile2)
    DEFINE_SETTINGFACT(requestControlAllowTakeover)
    DEFINE_SETTINGFACT(requestControlTimeout)
    DEFINE_SETTINGFACT(enableAutomaticMissionPopups)
    DEFINE_SETTINGFACT(allowForceArm)
    DEFINE_SETTINGFACT(weatherCheck)
    DEFINE_SETTINGFACT(windLimitMultiRotor)
    DEFINE_SETTINGFACT(windLimitFixedWing)
    DEFINE_SETTINGFACT(windLimitVtol)
    DEFINE_SETTINGFACT(windLimitRover)
    DEFINE_SETTINGFACT(windLimitBoat)
    DEFINE_SETTINGFACT(windLimitOther)
    DEFINE_SETTINGFACT(aisVessels)
    DEFINE_SETTINGFACT(aisAlertDistance)
    DEFINE_SETTINGFACT(aisAlertTime)
    DEFINE_SETTINGFACT(aisNetworkSource)
    DEFINE_SETTINGFACT(aisNetworkHost)
    DEFINE_SETTINGFACT(aisNetworkPort)
};
