#pragma once

#include <QtQmlIntegration/QtQmlIntegration>

#include "SettingsGroup.h"

class FlightMapSettings : public SettingsGroup
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("")
public:
    FlightMapSettings(QObject* parent = nullptr);


    DEFINE_SETTING_NAME_GROUP()
    DEFINE_SETTINGFACT(mapProvider)
    DEFINE_SETTINGFACT(mapType)
    /// The elevation provider the 3D map's terrain is shaped from, by its provider type
    DEFINE_SETTINGFACT(elevationProvider)
    DEFINE_SETTINGFACT(seaMarksOverlay)
};
