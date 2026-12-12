import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Full-width alert for a critical battery: states what the vehicle is doing and offers the two choices that matter.
/// It replaces the caution banner's role at the top of the Fly view while the battery stays critical.
Rectangle {
    id: control

    property var guidedController

    property var    _vehicle:           QGroundControl.multiVehicleManager.activeVehicle
    property var    _battery:           null    ///< Most depleted battery in a critical state, null when none
    property bool   _dismissed:         false   ///< "Keep returning" hides the alert until the state changes
    readonly property bool _returning:  !!_vehicle && _vehicle.flightMode === _vehicle.rtlFlightMode
    readonly property bool _landing:    !!_vehicle && _vehicle.landing
    readonly property real _percent:    _battery ? _battery.percentRemaining.rawValue : NaN
    readonly property real _secondsLeft: _battery ? _battery.timeRemaining.rawValue : NaN

    function _isCritical(state) {
        return state === MAVLinkEnums.MAV_BATTERY_CHARGE_STATE_CRITICAL
            || state === MAVLinkEnums.MAV_BATTERY_CHARGE_STATE_EMERGENCY
            || state === MAVLinkEnums.MAV_BATTERY_CHARGE_STATE_FAILED
            || state === MAVLinkEnums.MAV_BATTERY_CHARGE_STATE_UNHEALTHY
    }

    function _updateBattery() {
        let worst = null
        if (_vehicle && _vehicle.armed) {
            for (let i = 0; i < _vehicle.batteries.count; i++) {
                const battery = _vehicle.batteries.get(i)
                if (_isCritical(battery.chargeState.rawValue)
                        && (!worst || battery.percentRemaining.rawValue < worst.percentRemaining.rawValue)) {
                    worst = battery
                }
            }
        }
        if (!worst) {
            _dismissed = false
        }
        _battery = worst
    }

    function _title() {
        if (_landing) {
            return qsTr("Battery critical, landing")
        }
        return _returning ? qsTr("Battery critical, returning home") : qsTr("Battery critical")
    }

    function _detail() {
        let parts = []
        if (!isNaN(_percent)) {
            parts.push(isNaN(_secondsLeft) || _secondsLeft <= 0
                       ? qsTr("%1% left.").arg(Math.round(_percent))
                       : qsTr("%1% left, about %2 min of flight.").arg(Math.round(_percent)).arg(Math.max(1, Math.round(_secondsLeft / 60))))
        }
        if (_vehicle && !isNaN(_vehicle.distanceToHome.rawValue)) {
            parts.push(qsTr("Home is %1 %2 away.").arg(_vehicle.distanceToHome.valueString).arg(_vehicle.distanceToHome.units))
        }
        if (!_returning && !_landing) {
            parts.push(qsTr("Return home or land now."))
        }
        return parts.join(" ")
    }

    implicitHeight: ScreenTools.defaultFontPixelHeight * 4.6
    radius:         ScreenTools.defaultFontPixelHeight * 1.25
    color:          qgcPal.errorIndicator
    clip:           true
    visible:        !!_battery && !_dismissed

    QGCPalette { id: qgcPal }

    Timer {
        interval:           1000
        running:            !!control._vehicle
        repeat:             true
        triggeredOnStart:   true
        onTriggered:        control._updateBattery()
    }

    RowLayout {
        anchors.fill:           parent
        anchors.rightMargin:    ScreenTools.defaultFontPixelWidth * 1.5
        spacing:                ScreenTools.defaultFontPixelWidth * 2

        Rectangle {
            Layout.fillHeight:      true
            // The banner's fixed height, not this item's: a width that follows the height the layout gives loops it
            Layout.preferredWidth:  control.implicitHeight
            color:                  Qt.darker(qgcPal.errorIndicator, 1.2)

            QGCColoredImage {
                anchors.centerIn:   parent
                width:              parent.width * 0.45
                height:             width
                source:             "/res/WarningEmergency.svg"
                color:              qgcPal.indicatorText
            }
        }

        ColumnLayout {
            Layout.fillWidth:   true
            spacing:            ScreenTools.defaultFontPixelHeight * 0.15

            QGCLabel {
                Layout.fillWidth:   true
                text:               control._title()
                color:              qgcPal.indicatorText
                font.weight:        Font.Bold
                font.pointSize:     ScreenTools.largeFontPointSize * 1.15
                elide:              Text.ElideRight
            }

            QGCLabel {
                Layout.fillWidth:   true
                text:               control._detail()
                color:              qgcPal.indicatorText
                wrapMode:           Text.WordWrap
            }
        }

        AlertButton {
            text:       control._returning ? qsTr("Land here now") : qsTr("Return home")
            visible:    !!control.guidedController
                        && (control._returning ? control.guidedController.showLand : control.guidedController.showRTL)
            onClicked:  control.guidedController.confirmAction(control._returning ? control.guidedController.actionLand
                                                                                   : control.guidedController.actionRTL)
        }

        AlertButton {
            filled:     true
            text:       control._returning ? qsTr("Keep returning") : qsTr("Land here")
            visible:    control._returning || (!!control.guidedController && control.guidedController.showLand)
            onClicked: {
                if (control._returning) {
                    control._dismissed = true
                } else {
                    control.guidedController.confirmAction(control.guidedController.actionLand)
                }
            }
        }
    }

    // Button drawn on the alert color: white outline, or white fill for the recommended choice
    component AlertButton: Rectangle {
        id: alertButton

        property alias text:    buttonLabel.text
        property bool  filled:  false

        signal clicked()

        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2.8
        Layout.preferredWidth:  buttonLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 4
        radius:                 ScreenTools.defaultFontPixelHeight * 0.55
        color:                  filled ? qgcPal.indicatorText : "transparent"
        border.color:           qgcPal.indicatorText
        border.width:           2

        QGCLabel {
            id:                 buttonLabel
            anchors.centerIn:   parent
            color:              alertButton.filled ? qgcPal.errorIndicator : qgcPal.indicatorText
            font.weight:        Font.DemiBold
            font.pointSize:     ScreenTools.mediumFontPointSize
        }

        QGCMouseArea {
            anchors.fill:   parent
            onClicked:      alertButton.clicked()
        }
    }
}
