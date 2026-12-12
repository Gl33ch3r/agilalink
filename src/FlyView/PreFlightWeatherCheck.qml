import QtQuick

import QGroundControl
import QGroundControl.Controls

/// The weather at the vehicle, checked against the wind limit for its type. A failure, or no weather data, can be
/// overridden. With the weather check off in the Fly View settings it is a manual check.
PreFlightCheckButton {
    name:                           qsTr("Weather")
    manualText:                     _weather.enabled ? "" : qsTr("Wind and weather OK for your platform?")
    telemetryFailure:               _weather.enabled && !_weather.passed
    telemetryTextFailure:           _failureText()
    allowTelemetryFailureOverride:  true
    passedText:                     _summary()

    property var _vehicle: globals.activeVehicle

    function _speed(metersSecond) {
        return QGroundControl.unitsConversion.metersSecondToAppSettingsSpeedUnits(metersSecond).toFixed(1) + " " +
               QGroundControl.unitsConversion.appSettingsSpeedUnitsString
    }

    function _summary() {
        if (!_weather.valid) {
            return ""
        }
        let parts = [qsTr("wind %1, gusts %2").arg(_speed(_weather.windSpeed)).arg(_speed(_weather.windGusts))]
        if (_weather.description !== "") {
            parts.push(_weather.description.toLowerCase())
        }
        return parts.join(", ")
    }

    function _failureText() {
        if (!_weather.valid) {
            return _weather.loading ? qsTr("Checking the weather…")
                                    : qsTr("No weather data. Check the wind and rain yourself, then click to confirm.")
        }
        let problems = []
        if (!_weather.windOk) {
            problems.push(qsTr("wind %1 is above the %2 limit").arg(_speed(_weather.windSpeed)).arg(_speed(_weather.windLimit)))
        }
        if (!_weather.gustsOk) {
            problems.push(qsTr("gusts reach %1").arg(_speed(_weather.windGusts)))
        }
        if (!_weather.rainOk) {
            problems.push(_weather.description !== "" ? _weather.description.toLowerCase() : qsTr("rain"))
        }
        return qsTr("Warning - %1. Click to fly anyway.").arg(problems.join(", "))
    }

    WeatherCheck {
        id:             _weather
        vehicleKind:    PreFlightVehicleKind.of(_vehicle)
        coordinate:     PreFlightVehicleKind.place(_vehicle)
    }
}
