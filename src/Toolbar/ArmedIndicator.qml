import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Arming state beside the flight mode in the top bar's mode pill
Item {
    id:             control
    objectName:     "toolbar_armedIndicator"
    implicitWidth:  armedLabel.implicitWidth

    property var  _activeVehicle:   QGroundControl.multiVehicleManager.activeVehicle
    property bool _armed:           _activeVehicle ? _activeVehicle.armed : false

    QGCPalette { id: qgcPal }

    QGCLabel {
        id:                     armedLabel
        anchors.verticalCenter: parent.verticalCenter
        text:                   "· " + (control._armed ? qsTr("Armed") : qsTr("Disarmed"))
        color:                  qgcPal.textSecondary
    }
}
