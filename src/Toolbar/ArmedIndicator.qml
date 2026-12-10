import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Status rail readout for the motors' armed state
Item {
    id:             control
    objectName:     "toolbar_armedIndicator"
    implicitWidth:  readout.implicitWidth

    property var  _activeVehicle:   QGroundControl.multiVehicleManager.activeVehicle
    property bool _armed:           _activeVehicle ? _activeVehicle.armed : false

    QGCPalette { id: qgcPal }

    ToolbarReadout {
        id:                     readout
        anchors.verticalCenter: parent.verticalCenter
        label:                  qsTr("Motors")

        ToolbarValueLabel {
            text:   control._armed ? qsTr("Armed") : qsTr("Disarmed")
            color:  control._armed ? qgcPal.colorRed : qgcPal.textPrimary
        }
    }
}
