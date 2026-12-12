import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.FactControls
import QGroundControl.Controls

Item {
    implicitWidth:  mainLayout.implicitWidth
    implicitHeight: mainLayout.implicitHeight
    width:          parent.width  // grows when Loader is wider than implicitWidth

    FactPanelController { id: controller }

    function _value(name) {
        if (!controller.parameterExists(-1, name)) {
            return qsTr("n/a")
        }
        const fact = controller.getParameterFact(-1, name)
        return fact.enumStrings.length > 0 ? fact.enumStringValue : fact.valueString + " " + fact.units
    }

    ColumnLayout {
        id:         mainLayout
        width:      parent.width
        spacing:    0

        VehicleSummaryRow {
            labelText: qsTr("Cruise speed")
            valueText: _value("CRUISE_SPEED")
        }

        VehicleSummaryRow {
            labelText: qsTr("Waypoint radius")
            valueText: _value("WP_RADIUS")
        }

        VehicleSummaryRow {
            labelText: qsTr("Loiter radius")
            valueText: _value("LOIT_RADIUS")
        }

        VehicleSummaryRow {
            labelText: qsTr("Failsafe action")
            valueText: _value("FS_ACTION")
        }
    }
}
