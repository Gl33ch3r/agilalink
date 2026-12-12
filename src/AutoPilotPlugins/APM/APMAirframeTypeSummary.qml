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

    APMAirframeTypeController { id: controller }

    readonly property var _type: controller.types.find(t => t.id === controller.detectedType) || null

    ColumnLayout {
        id:         mainLayout
        width:      parent.width
        spacing:    0

        VehicleSummaryRow {
            labelText: qsTr("Airframe")
            valueText: _type ? _type.name + " · " + _type.subtitle : qsTr("Not set")
        }

        VehicleSummaryRow {
            labelText: qsTr("Outputs in use")
            valueText: controller.outputs.length
        }

        VehicleSummaryRow {
            labelText: qsTr("Firmware Version")
            valueText: globals.activeVehicle.firmwareMajorVersion == -1 ? qsTr("Unknown") : globals.activeVehicle.firmwareMajorVersion + "." + globals.activeVehicle.firmwareMinorVersion + "." + globals.activeVehicle.firmwarePatchVersion + globals.activeVehicle.firmwareVersionTypeString
        }
    }
}
