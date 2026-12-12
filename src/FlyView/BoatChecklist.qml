import QtQuick
import QtQuick.Controls
import QtQml.Models

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

Item {
    property var model: listModel
    PreFlightCheckModel {
        id:     listModel
        PreFlightCheckGroup {
            name: qsTr("Boat Initial Checks")

            PreFlightCheckButton {
                name:           qsTr("Hull")
                manualText:     qsTr("Hatches sealed and no water inside the hull?")
            }

            PreFlightCheckButton {
                name:           qsTr("Propulsion")
                manualText:     qsTr("Propellers or water jet free of weeds and debris? Rudder moves freely?")
            }

            PreFlightBatteryCheck {
                failurePercent:                 40
                allowFailurePercentOverride:    false
            }

            PreFlightSensorsHealthCheck {
            }

            PreFlightGPSCheck {
                failureSatCount:        9
                allowOverrideSatCount:  true
            }

            PreFlightRCCheck {
            }
        }

        PreFlightCheckGroup {
            name: qsTr("Please arm the vehicle here")

            PreFlightCheckButton {
                name:           qsTr("Mission")
                manualText:     qsTr("Mission avoids shallows, moorings and other vessels?")
            }

            PreFlightSoundCheck {
            }
        }

        PreFlightCheckGroup {
            name: qsTr("Last preparations before launch")

            PreFlightWeatherCheck {
            }

            PreFlightCheckButton {
                name:           qsTr("Recovery")
                manualText:     qsTr("Recovery boat or line ready, kill switch within reach?")
            }

            PreFlightCheckButton {
                name:           qsTr("Launch area")
                manualText:     qsTr("Launch area clear of swimmers and boats?")
            }
        }
    }
}
