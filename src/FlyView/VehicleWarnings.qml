import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Caution pill for conditions that keep the vehicle from arming: the cause in amber, then what to do about it
GlassPanel {
    id: control

    property var  _activeVehicle:       QGroundControl.multiVehicleManager.activeVehicle
    property bool _noGPSLockVisible:    _activeVehicle && _activeVehicle.requiresGpsFix && !_activeVehicle.coordinate.isValid
    property bool _prearmErrorVisible:  _activeVehicle && !_activeVehicle.armed && _activeVehicle.prearmError && !_activeVehicle.healthAndArmingCheckReport.supported
    readonly property real _maxWidth:   ScreenTools.defaultFontPixelWidth * 80

    implicitWidth:  Math.min(layout.implicitWidth + ScreenTools.defaultFontPixelWidth * 3, _maxWidth)
    implicitHeight: Math.max(layout.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.9, ScreenTools.defaultFontPixelHeight * 2.6)
    radius:         Math.min(height / 2, ScreenTools.defaultFontPixelHeight * 1.3)
    strong:         true
    visible:        _noGPSLockVisible || _prearmErrorVisible

    QGCPalette { id: qgcPal }

    RowLayout {
        id:                     layout
        anchors.left:           parent.left
        anchors.right:          parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin:     ScreenTools.defaultFontPixelWidth
        anchors.rightMargin:    ScreenTools.defaultFontPixelWidth * 2
        spacing:                ScreenTools.defaultFontPixelWidth

        Rectangle {
            Layout.alignment:       Qt.AlignTop
            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.5
            Layout.preferredHeight: Layout.preferredWidth
            radius:                 width / 2
            color:                  Qt.alpha(qgcPal.alertBackground, 0.18)

            QGCLabel {
                anchors.centerIn:   parent
                text:               "!"
                color:              qgcPal.alertBackground
                font.weight:        Font.Bold
            }
        }

        QGCLabel {
            Layout.fillWidth:       true
            Layout.maximumWidth:    control._maxWidth - ScreenTools.defaultFontPixelWidth * 6
            wrapMode:               Text.WordWrap
            textFormat:             Text.StyledText
            color:                  qgcPal.textSecondary
            text: {
                const title = control._noGPSLockVisible ? qsTr("No GPS lock") : qsTr("Can't arm yet")
                const detail = control._noGPSLockVisible ? qsTr("Wait for a position fix before arming.")
                             : (control._activeVehicle ? qsTr("%1. Resolve it to arm the vehicle.").arg(control._activeVehicle.prearmError) : "")
                return "<b><font color=\"" + qgcPal.alertBackground + "\">" + title + "</font></b>&nbsp;&nbsp;" + detail
            }
        }
    }
}
