import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Arming state chip beside the flight mode in the top bar: quiet when disarmed, red when armed
Rectangle {
    id:             control
    objectName:     "toolbar_armedIndicator"
    implicitWidth:  armedLabel.implicitWidth + ScreenTools.defaultFontPixelHeight * 1.5
    radius:         height / 2
    color:          _armed ? Qt.alpha(qgcPal.colorRed, 0.14) : qgcPal.windowPanel
    border.color:   _armed ? Qt.alpha(qgcPal.colorRed, 0.45) : qgcPal.borderSubtle

    property var  _activeVehicle:   QGroundControl.multiVehicleManager.activeVehicle
    property bool _armed:           _activeVehicle ? _activeVehicle.armed : false

    QGCPalette { id: qgcPal }

    QGCLabel {
        id:                 armedLabel
        anchors.centerIn:   parent
        text:               control._armed ? qsTr("ARMED") : qsTr("DISARMED")
        color:              control._armed ? qgcPal.colorRed : qgcPal.textSecondary
        font.weight:        Font.Bold
        font.pointSize:     ScreenTools.smallFontPointSize
        font.letterSpacing: 1
    }
}
