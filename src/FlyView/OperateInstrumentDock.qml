import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

/// Instrument dock along the bottom of the Operate view: the values a pilot reads most, in one glass bar. An aircraft
/// shows the attitude, airspeed, altitude, climb and heading; a boat shows its speed in knots, heading, course and
/// throttle. Both end with the battery.
Item {
    id: control

    property var vehicle: null

    readonly property bool _hasVehicle:     !!vehicle
    readonly property bool _boat:           _hasVehicle && vehicle.boat
    readonly property bool _fixedWing:      _hasVehicle && (vehicle.fixedWing || vehicle.vtol)
    readonly property var  _battery:        _hasVehicle && vehicle.batteries.count > 0 ? vehicle.batteries.get(0) : null
    readonly property real _batteryPercent: _battery && !isNaN(_battery.percentRemaining.rawValue) ? _battery.percentRemaining.rawValue : NaN
    readonly property real _reservePercent: QGroundControl.settingsManager.appSettings.batteryPercentRemainingAnnounce.rawValue
    readonly property real _padding:        ScreenTools.defaultFontPixelHeight * 0.6
    readonly property real _valuePointSize: ScreenTools.defaultFontPointSize * 1.6

    implicitWidth:  row.implicitWidth + _padding * 2
    implicitHeight: row.implicitHeight + _padding * 2

    QGCPalette { id: qgcPal }

    function _cooked(fact, decimals) {
        return fact && !isNaN(fact.value) ? Number(fact.value).toFixed(decimals) : "--"
    }

    function _signed(fact) {
        if (!fact || isNaN(fact.value)) {
            return "--"
        }
        const value = Number(fact.value)
        return (value > 0.05 ? "+" : value < -0.05 ? "−" : "") + Math.abs(value).toFixed(1)
    }

    function _degrees(fact) {
        return fact && !isNaN(fact.rawValue) ? Math.round((fact.rawValue + 360) % 360).toString().padStart(3, "0") + "°" : "--"
    }

    function _compass(fact) {
        if (!fact || isNaN(fact.rawValue)) {
            return ""
        }
        const points = [qsTr("N"), qsTr("NE"), qsTr("E"), qsTr("SE"), qsTr("S"), qsTr("SW"), qsTr("W"), qsTr("NW")]
        return points[Math.round(((fact.rawValue + 360) % 360) / 45) % 8]
    }

    function _knots(fact) {
        return fact && !isNaN(fact.rawValue) ? (fact.rawValue * 1.943844).toFixed(1) : "--"
    }

    function _hours(seconds) {
        if (isNaN(seconds) || seconds <= 0) {
            return ""
        }
        const minutes = Math.round(seconds / 60)
        return minutes >= 60 ? qsTr("%1 h %2 m").arg(Math.floor(minutes / 60)).arg(minutes % 60) : qsTr("%1 min").arg(minutes)
    }

    GlassPanel {
        anchors.fill:   parent
        radius:         ScreenTools.defaultFontPixelHeight * 1.125
        strong:         true
    }

    RowLayout {
        id:                 row
        anchors.centerIn:   parent
        spacing:            0

        AttitudeBall {
            objectName:             "operateDock_attitude"
            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 3.6
            Layout.preferredHeight: Layout.preferredWidth
            Layout.rightMargin:     control._padding
            vehicle:                control.vehicle
            visible:                !control._boat
        }

        Instrument {
            objectName: "operateDock_speed"
            label:      control._boat ? qsTr("Speed") : (control._fixedWing ? qsTr("Airspeed") : qsTr("Speed"))
            value:      control._boat ? control._knots(control._hasVehicle ? control.vehicle.groundSpeed : null)
                                      : control._cooked(control._hasVehicle ? (control._fixedWing ? control.vehicle.airSpeed : control.vehicle.groundSpeed) : null, 1)
            unit:       control._boat ? qsTr("kn") : QGroundControl.unitsConversion.appSettingsSpeedUnitsString
            detail:     control._fixedWing && control._hasVehicle ? qsTr("GS %1").arg(control._cooked(control.vehicle.groundSpeed, 1)) : ""
        }

        Instrument {
            objectName: "operateDock_altitude"
            visible:    !control._boat
            label:      qsTr("Altitude")
            value:      control._cooked(control._hasVehicle ? control.vehicle.altitudeRelative : null, 0)
            unit:       control._hasVehicle ? control.vehicle.altitudeRelative.units : ""
            detail:     control._hasVehicle && !isNaN(control.vehicle.altitudeAMSL.value)
                        ? qsTr("AMSL %1").arg(control._cooked(control.vehicle.altitudeAMSL, 0)) : ""
        }

        Instrument {
            objectName: "operateDock_climb"
            visible:    !control._boat
            label:      qsTr("Climb")
            value:      control._signed(control._hasVehicle ? control.vehicle.climbRate : null)
            unit:       control._hasVehicle ? control.vehicle.climbRate.units : ""
            valueColor: !control._hasVehicle ? qgcPal.textPrimary
                        : (control.vehicle.climbRate.rawValue > 0.05 ? qgcPal.successText
                        : (control.vehicle.climbRate.rawValue < -0.05 ? qgcPal.warningText : qgcPal.textPrimary))
        }

        Instrument {
            objectName: "operateDock_heading"
            label:      qsTr("Heading")
            value:      control._degrees(control._hasVehicle ? control.vehicle.heading : null)
            detail:     control._boat && control._hasVehicle ? qsTr("COG %1").arg(control._degrees(control.vehicle.gps.courseOverGround))
                                                             : control._compass(control._hasVehicle ? control.vehicle.heading : null)
        }

        Instrument {
            objectName: "operateDock_throttle"
            visible:    control._boat
            label:      qsTr("Throttle")
            value:      control._hasVehicle && !isNaN(control.vehicle.throttlePct.rawValue) ? control.vehicle.throttlePct.rawValue.toFixed(0) : "--"
            unit:       "%"
        }

        // Battery: a ring of what is left, the voltage and the time left
        RowLayout {
            objectName:         "operateDock_battery"
            Layout.leftMargin:  control._padding * 1.4
            Layout.rightMargin: control._padding * 0.6
            spacing:            control._padding

            Item {
                Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 3.2
                Layout.preferredHeight: Layout.preferredWidth

                readonly property color _ringColor: isNaN(control._batteryPercent) ? qgcPal.textTertiary
                                                    : (control._batteryPercent <= control._reservePercent ? qgcPal.errorText
                                                    : (control._batteryPercent <= control._reservePercent + 15 ? qgcPal.warningText
                                                    : (control._boat ? qgcPal.colorBlue : qgcPal.accentAlt)))
                on_RingColorChanged: ring.requestPaint()

                Canvas {
                    id:             ring
                    anchors.fill:   parent

                    readonly property real _fraction: isNaN(control._batteryPercent) ? 0 : Math.min(1, Math.max(0, control._batteryPercent / 100))
                    on_FractionChanged: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        const line = width * 0.11
                        const r = (Math.min(width, height) - line) / 2
                        if (!(r > 0)) {
                            return
                        }
                        ctx.lineWidth = line
                        ctx.lineCap = "round"
                        ctx.strokeStyle = Qt.alpha(qgcPal.textPrimary, 0.1)
                        ctx.beginPath()
                        ctx.arc(width / 2, height / 2, r, 0, Math.PI * 2)
                        ctx.stroke()
                        if (_fraction > 0) {
                            ctx.strokeStyle = parent._ringColor
                            ctx.beginPath()
                            ctx.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * _fraction)
                            ctx.stroke()
                        }
                    }
                }

                QGCLabel {
                    anchors.centerIn:   parent
                    text:               isNaN(control._batteryPercent) ? "--" : Math.round(control._batteryPercent) + "%"
                    font.family:        ScreenTools.numericFontFamily
                    font.weight:        Font.Bold
                    font.pointSize:     ScreenTools.smallFontPointSize
                }
            }

            ColumnLayout {
                spacing: 0

                QGCLabel {
                    text:               qsTr("BATTERY")
                    color:              qgcPal.textSecondary
                    font.pointSize:     ScreenTools.smallFontPointSize * 0.85
                    font.letterSpacing: 0.6
                }

                QGCLabel {
                    text:           control._battery && !isNaN(control._battery.voltage.rawValue)
                                    ? control._battery.voltage.rawValue.toFixed(1) + " V" : "--"
                    font.family:    ScreenTools.numericFontFamily
                    font.weight:    Font.DemiBold
                }

                QGCLabel {
                    text:           control._battery ? control._hours(control._battery.timeRemaining.rawValue) : ""
                    color:          qgcPal.textSecondary
                    font.family:    ScreenTools.numericFontFamily
                    font.pointSize: ScreenTools.smallFontPointSize
                    visible:        text !== ""
                }
            }
        }
    }

    /// One reading: its name, the value with its unit, and a detail line, with a divider on its right
    component Instrument: Item {
        id: instrument

        property string label
        property string value
        property string unit
        property string detail
        property color  valueColor: qgcPal.textPrimary

        Layout.fillHeight:  true
        implicitWidth:      Math.max(ScreenTools.defaultFontPixelHeight * 5.2, column.implicitWidth + ScreenTools.defaultFontPixelHeight * 1.6)
        implicitHeight:     column.implicitHeight

        ColumnLayout {
            id:                     column
            anchors.left:           parent.left
            anchors.leftMargin:     ScreenTools.defaultFontPixelHeight * 0.8
            anchors.verticalCenter: parent.verticalCenter
            spacing:                0

            QGCLabel {
                text:               instrument.label.toUpperCase()
                color:              qgcPal.textSecondary
                font.pointSize:     ScreenTools.smallFontPointSize * 0.85
                font.letterSpacing: 0.6
            }

            Row {
                spacing: ScreenTools.defaultFontPixelWidth * 0.35

                QGCLabel {
                    id:                 valueLabel
                    text:               instrument.value
                    color:              instrument.valueColor
                    font.family:        ScreenTools.numericFontFamily
                    font.weight:        Font.DemiBold
                    font.pointSize:     control._valuePointSize
                    font.letterSpacing: -ScreenTools.defaultFontPixelWidth * 0.08
                }

                QGCLabel {
                    anchors.baseline:   valueLabel.baseline
                    text:               instrument.unit
                    color:              qgcPal.textSecondary
                    font.pointSize:     ScreenTools.smallFontPointSize * 0.9
                    visible:            text !== ""
                }
            }

            QGCLabel {
                text:           instrument.detail
                color:          qgcPal.textSecondary
                font.family:    ScreenTools.numericFontFamily
                font.pointSize: ScreenTools.smallFontPointSize * 0.9
                visible:        text !== ""
            }
        }

        Rectangle {
            anchors.right:          parent.right
            anchors.verticalCenter: parent.verticalCenter
            width:                  1
            height:                 parent.height * 0.8
            color:                  qgcPal.glassBorder
        }
    }
}
