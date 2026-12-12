import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

/// Telemetry tiles beside the Fly view map: attitude, altitude, ground speed, and battery with mission progress. A boat
/// shows its heading and course in place of altitude, and its speed in knots.
ColumnLayout {
    id: control

    property var missionController

    property var    _vehicle:           QGroundControl.multiVehicleManager.activeVehicle
    readonly property bool _hasVehicle: !!_vehicle
    readonly property bool _boat:       _hasVehicle && _vehicle.boat
    readonly property var  _battery:    _hasVehicle && _vehicle.batteries.count > 0 ? _vehicle.batteries.get(0) : null
    // Flight time is a vehicle fact without its own property
    readonly property var  _flightTime: _hasVehicle ? _vehicle.getFact("flightTime") : null
    // The first visual item is the mission settings item, not a waypoint
    readonly property int  _missionItemCount:   missionController ? Math.max(0, missionController.visualItems.count - 1) : 0
    readonly property int  _currentItem:        missionController ? missionController.currentMissionIndex : -1
    readonly property real _bigPointSize:       ScreenTools.defaultFontPointSize * 2.4

    function _factValue(fact) {
        return fact && !isNaN(fact.rawValue) ? fact.valueString : "--"
    }

    function _degrees(fact) {
        return fact && !isNaN(fact.rawValue) ? Math.round(fact.rawValue).toString().padStart(3, "0") : "--"
    }

    function _knots(fact) {
        return fact && !isNaN(fact.rawValue) ? (fact.rawValue * 1.943844).toFixed(1) : "--"
    }

    function _speed(metersSecond) {
        return isNaN(metersSecond) ? "--" : QGroundControl.unitsConversion.metersSecondToAppSettingsSpeedUnits(metersSecond).toFixed(1)
    }

    function _minutes(seconds) {
        if (isNaN(seconds)) {
            return "--"
        }
        const total = Math.round(seconds)
        return Math.floor(total / 60) + ":" + String(total % 60).padStart(2, "0")
    }

    function _compass(degrees) {
        const points = [qsTr("N"), qsTr("NE"), qsTr("E"), qsTr("SE"), qsTr("S"), qsTr("SW"), qsTr("W"), qsTr("NW")]
        return isNaN(degrees) ? "" : points[Math.round(degrees / 45) % 8]
    }

    function _signed(fact) {
        if (!fact || isNaN(fact.rawValue)) {
            return "--"
        }
        return (fact.rawValue > 0 ? "+" : fact.rawValue < 0 ? "−" : "") + Math.abs(fact.rawValue).toFixed(1)
    }

    spacing: ScreenTools.defaultFontPixelHeight * 0.75

    QGCPalette { id: qgcPal }

    // The weather matters before arming, so the tile goes once the vehicle is armed
    BentoTile {
        objectName:             "flyTelemetry_weather"
        Layout.fillWidth:       true
        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 6.2
        visible:                control._hasVehicle && !control._vehicle.armed && weather.enabled
        title:                  qsTr("Weather")
        detail:                 weather.valid ? [weather.description, isNaN(weather.temperature) ? "" : Math.round(weather.temperature) + " °C"]
                                                .filter(text => text !== "").join(" · ")
                                              : (weather.loading ? qsTr("checking…") : qsTr("no data"))

        WeatherCheck {
            id:             weather
            vehicleKind:    PreFlightVehicleKind.of(control._vehicle)
            coordinate:     PreFlightVehicleKind.place(control._vehicle)
        }

        GridLayout {
            anchors.left:   parent.left
            anchors.right:  parent.right
            columns:        2
            columnSpacing:  ScreenTools.defaultFontPixelWidth
            rowSpacing:     ScreenTools.defaultFontPixelHeight * 0.2

            KeyLabel { text: qsTr("Wind") }
            ValueLabel {
                text:   weather.valid ? (control._speed(weather.windSpeed) + " " + QGroundControl.unitsConversion.appSettingsSpeedUnitsString +
                                         "  " + control._compass(weather.windDirection)) : "--"
                color:  weather.valid && !weather.windOk ? qgcPal.warningText : qgcPal.textPrimary
            }
            KeyLabel { text: qsTr("Gusts") }
            ValueLabel {
                text:   weather.valid ? control._speed(weather.windGusts) + " " + QGroundControl.unitsConversion.appSettingsSpeedUnitsString : "--"
                color:  weather.valid && !weather.gustsOk ? qgcPal.warningText : qgcPal.textPrimary
            }
            QGCLabel {
                Layout.columnSpan:  2
                Layout.fillWidth:   true
                elide:              Text.ElideRight
                font.pointSize:     ScreenTools.smallFontPointSize
                color:              !weather.valid ? qgcPal.textSecondary : (weather.passed ? qgcPal.successText : qgcPal.warningText)
                text: {
                    if (!weather.valid) {
                        return weather.errorString !== "" ? qsTr("Weather unavailable") : ""
                    }
                    const limit = control._speed(weather.windLimit) + " " + QGroundControl.unitsConversion.appSettingsSpeedUnitsString
                    if (weather.passed) {
                        return qsTr("Within the %1 wind limit").arg(limit)
                    }
                    return weather.rainOk ? qsTr("Above the %1 wind limit").arg(limit) : qsTr("Rain at the vehicle")
                }
            }
        }
    }

    // Learns the flight time on a full battery from each flight of the vehicle
    FlightTimeHistory {
        vehicle:        control._vehicle
        vehicleKind:    PreFlightVehicleKind.of(control._vehicle)
    }

    ReturnHomeCheck {
        id:             returnHome
        vehicle:        control._vehicle
        vehicleKind:    PreFlightVehicleKind.of(control._vehicle)
        windSpeed:      weather.valid ? weather.windSpeed : NaN
        windDirection:  weather.valid ? weather.windDirection : NaN
    }

    // In place of the weather once the vehicle is armed: whether the battery still takes it home
    BentoTile {
        objectName:             "flyTelemetry_returnHome"
        Layout.fillWidth:       true
        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 6.2
        visible:                control._hasVehicle && control._vehicle.armed && returnHome.active
        title:                  qsTr("Return home")
        detail:                 returnHome.level === ReturnHomeCheck.LevelNow ? qsTr("go home now")
                                : returnHome.level === ReturnHomeCheck.LevelSoon ? qsTr("go home soon") : qsTr("battery OK")

        GridLayout {
            anchors.left:   parent.left
            anchors.right:  parent.right
            columns:        2
            columnSpacing:  ScreenTools.defaultFontPixelWidth
            rowSpacing:     ScreenTools.defaultFontPixelHeight * 0.2

            KeyLabel { text: qsTr("Home in") }
            ValueLabel { text: isFinite(returnHome.timeToHome) ? control._minutes(returnHome.timeToHome) : qsTr("too windy") }
            KeyLabel { text: qsTr("Battery") }
            ValueLabel { text: control._minutes(returnHome.timeLeft) }
            QGCLabel {
                Layout.columnSpan:  2
                Layout.fillWidth:   true
                elide:              Text.ElideRight
                font.pointSize:     ScreenTools.smallFontPointSize
                color:              returnHome.level === ReturnHomeCheck.LevelOk ? qgcPal.successText : qgcPal.warningText
                text:               isFinite(returnHome.timeToHome)
                                    ? qsTr("%1 to spare before the reserve").arg(control._minutes(Math.max(0, returnHome.timeLeft - returnHome.timeToHome)))
                                    : qsTr("The wind is too strong to make it home")
            }
        }
    }

    BentoTile {
        objectName:         "flyTelemetry_attitude"
        Layout.fillWidth:   true
        Layout.fillHeight:  true
        title:              qsTr("Attitude")
        detail:             control._hasVehicle ? qsTr("P %1° · R %2°").arg(control._signed(control._vehicle.pitch))
                                                                       .arg(control._signed(control._vehicle.roll)) : ""

        RowLayout {
            anchors.left:           parent.left
            anchors.right:          parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing:                ScreenTools.defaultFontPixelHeight * 0.875

            AttitudeBall {
                Layout.preferredWidth:  Math.min(ScreenTools.defaultFontPixelHeight * 6.5, parent.parent.height)
                Layout.preferredHeight: Layout.preferredWidth
                vehicle:                control._vehicle
            }

            GridLayout {
                Layout.fillWidth:   true
                columns:            2
                columnSpacing:      ScreenTools.defaultFontPixelWidth
                rowSpacing:         ScreenTools.defaultFontPixelHeight * 0.35

                KeyLabel { text: qsTr("Pitch") }
                ValueLabel { text: control._hasVehicle ? control._signed(control._vehicle.pitch) + "°" : "--" }
                KeyLabel { text: qsTr("Roll") }
                ValueLabel { text: control._hasVehicle ? control._signed(control._vehicle.roll) + "°" : "--" }
                KeyLabel { text: qsTr("Yaw rate") }
                ValueLabel { text: control._hasVehicle ? control._factValue(control._vehicle.yawRate) + "°/s" : "--" }
            }
        }
    }

    BentoTile {
        objectName:         "flyTelemetry_altitude"
        Layout.fillWidth:   true
        Layout.fillHeight:  true
        visible:            !control._boat
        title:              qsTr("Altitude")
        detail:             qsTr("rel. home")

        BigValue {
            id:     altitudeValue
            value:  control._hasVehicle ? control._factValue(control._vehicle.altitudeRelative) : "--"
            unit:   control._hasVehicle ? control._vehicle.altitudeRelative.units : ""
        }

        QGCLabel {
            anchors.top:        altitudeValue.bottom
            anchors.topMargin:  ScreenTools.defaultFontPixelHeight * 0.35
            text: {
                if (!control._hasVehicle || isNaN(control._vehicle.climbRate.rawValue)) {
                    return ""
                }
                const rate = control._vehicle.climbRate.rawValue
                const arrow = rate > 0.05 ? "▲ " : rate < -0.05 ? "▼ " : ""
                return arrow + control._vehicle.climbRate.valueString + " " + control._vehicle.climbRate.units
            }
            color:          control._hasVehicle && control._vehicle.climbRate.rawValue < -0.05 ? qgcPal.warningText : qgcPal.successText
            font.pointSize: ScreenTools.smallFontPointSize
        }

        Sparkline {
            x:              -parent.anchors.leftMargin
            width:          parent.width + parent.anchors.leftMargin + parent.anchors.rightMargin
            height:         Math.min(ScreenTools.defaultFontPixelHeight * 2.9, parent.height * 0.5)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: -parent.anchors.bottomMargin
            cornerRadius:   ScreenTools.defaultFontPixelHeight * 1.125
            active:         control._hasVehicle
            value:          control._hasVehicle ? control._vehicle.altitudeRelative.rawValue : NaN
            lineColor:      Qt.lighter(qgcPal.accent, 1.2)
        }
    }

    BentoTile {
        objectName:         "flyTelemetry_heading"
        Layout.fillWidth:   true
        Layout.fillHeight:  true
        visible:            control._boat
        title:              qsTr("Heading")
        detail:             qsTr("true")

        BigValue {
            id:     headingValue
            value:  control._boat ? control._degrees(control._vehicle.heading) + "°" : "--"
            unit:   ""
        }

        GridLayout {
            anchors.left:       parent.left
            anchors.right:      parent.right
            anchors.top:        headingValue.bottom
            anchors.topMargin:  ScreenTools.defaultFontPixelHeight * 0.35
            columns:            2
            columnSpacing:      ScreenTools.defaultFontPixelWidth
            rowSpacing:         ScreenTools.defaultFontPixelHeight * 0.2

            KeyLabel { text: qsTr("Course over ground") }
            ValueLabel { text: control._boat ? control._degrees(control._vehicle.gps.courseOverGround) + "°" : "--" }
            KeyLabel { text: qsTr("Throttle") }
            ValueLabel { text: control._boat ? control._factValue(control._vehicle.throttlePct) + "%" : "--" }
        }
    }

    BentoTile {
        objectName:         "flyTelemetry_speed"
        Layout.fillWidth:   true
        Layout.fillHeight:  true
        title:              control._boat ? qsTr("Speed") : qsTr("Ground speed")
        detail:             control._hasVehicle && !isNaN(control._vehicle.wind.speed.rawValue) && control._vehicle.wind.speed.rawValue > 0
                            ? qsTr("wind %1 %2").arg(control._vehicle.wind.speed.valueString).arg(control._vehicle.wind.speed.units)
                            : ""

        BigValue {
            id:     speedValue
            value:  control._boat ? control._knots(control._vehicle.groundSpeed)
                                  : (control._hasVehicle ? control._factValue(control._vehicle.groundSpeed) : "--")
            unit:   control._boat ? qsTr("kn") : (control._hasVehicle ? control._vehicle.groundSpeed.units : "")
        }

        RowLayout {
            anchors.top:        speedValue.bottom
            anchors.topMargin:  ScreenTools.defaultFontPixelHeight * 0.35
            spacing:            ScreenTools.defaultFontPixelWidth * 0.6
            visible:            control._hasVehicle

            QGCLabel {
                text:           qsTr("Distance to home")
                color:          qgcPal.textTertiary
                font.pointSize: ScreenTools.smallFontPointSize
            }

            QGCLabel {
                text:           control._hasVehicle ? control._factValue(control._vehicle.distanceToHome) + " " + control._vehicle.distanceToHome.units : ""
                font.family:    ScreenTools.numericFontFamily
                font.weight:    Font.DemiBold
                font.pointSize: ScreenTools.smallFontPointSize
            }
        }

        Sparkline {
            x:              -parent.anchors.leftMargin
            width:          parent.width + parent.anchors.leftMargin + parent.anchors.rightMargin
            height:         Math.min(ScreenTools.defaultFontPixelHeight * 2.9, parent.height * 0.5)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: -parent.anchors.bottomMargin
            cornerRadius:   ScreenTools.defaultFontPixelHeight * 1.125
            active:         control._hasVehicle
            value:          control._hasVehicle ? control._vehicle.groundSpeed.rawValue : NaN
            lineColor:      qgcPal.accentAlt
        }
    }

    BentoTile {
        objectName:         "flyTelemetry_battery"
        Layout.fillWidth:   true
        Layout.fillHeight:  true
        title:              control._missionItemCount > 0 ? qsTr("Battery & mission") : qsTr("Battery")

        ColumnLayout {
            anchors.left:           parent.left
            anchors.right:          parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing:                ScreenTools.defaultFontPixelHeight * 0.6

            RowLayout {
                Layout.fillWidth:   true
                spacing:            ScreenTools.defaultFontPixelHeight * 0.875

                Canvas {
                    id:                     chargeRing
                    Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 5.25
                    Layout.preferredHeight: Layout.preferredWidth

                    readonly property real _fraction: control._battery && !isNaN(control._battery.percentRemaining.rawValue)
                                                      ? Math.min(1, control._battery.percentRemaining.rawValue / 100) : 0

                    on_FractionChanged: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        if (!(width >= 8)) {
                            return
                        }
                        const lw = width * 0.095
                        const r = (width - lw) / 2
                        ctx.lineWidth = lw
                        ctx.lineCap = "round"
                        ctx.strokeStyle = qgcPal.windowInset
                        ctx.beginPath(); ctx.arc(width / 2, height / 2, r, 0, 2 * Math.PI); ctx.stroke()
                        if (_fraction > 0) {
                            const arc = ctx.createLinearGradient(0, 0, width, height)
                            arc.addColorStop(0, _fraction < 0.25 ? qgcPal.errorText : qgcPal.successText)
                            arc.addColorStop(1, _fraction < 0.25 ? qgcPal.warningText : qgcPal.accentAlt)
                            ctx.strokeStyle = arc
                            ctx.beginPath()
                            ctx.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * _fraction)
                            ctx.stroke()
                        }
                    }

                    QGCLabel {
                        anchors.centerIn:   parent
                        text:               control._battery && !isNaN(control._battery.percentRemaining.rawValue)
                                            ? Math.round(control._battery.percentRemaining.rawValue) + "%" : "--"
                        font.family:        ScreenTools.numericFontFamily
                        font.weight:        Font.DemiBold
                        font.pointSize:     ScreenTools.defaultFontPointSize * 1.2
                    }
                }

                GridLayout {
                    Layout.fillWidth:   true
                    columns:            2
                    columnSpacing:      ScreenTools.defaultFontPixelWidth
                    rowSpacing:         ScreenTools.defaultFontPixelHeight * 0.35

                    KeyLabel { text: qsTr("Voltage") }
                    ValueLabel { text: control._battery ? control._factValue(control._battery.voltage) + " " + control._battery.voltage.units : "--" }
                    KeyLabel { text: qsTr("Remaining") }
                    ValueLabel { text: control._battery && control._battery.timeRemainingStr.value !== "" ? control._battery.timeRemainingStr.value : "--" }
                    KeyLabel { text: qsTr("Flight") }
                    ValueLabel { text: control._flightTime ? control._flightTime.valueString : "--" }
                }
            }

            // Mission progress: a bar, then a chip per waypoint around the current one
            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 0.375
                radius:                 height / 2
                color:                  qgcPal.windowInset
                visible:                control._missionItemCount > 0

                Rectangle {
                    width:      parent.width * Math.min(1, Math.max(0, control._currentItem) / Math.max(1, control._missionItemCount))
                    height:     parent.height
                    radius:     height / 2
                    gradient:   AccentGradient { }
                }
            }

            RowLayout {
                id:                 chipRow
                Layout.fillWidth:   true
                spacing:            ScreenTools.defaultFontPixelHeight * 0.25
                visible:            control._missionItemCount > 0

                // At most seven chips, keeping the current waypoint in view
                readonly property int _firstItem: Math.max(1, Math.min(control._currentItem - 2, control._missionItemCount - 6))

                Repeater {
                    model: Math.min(7, control._missionItemCount)

                    Rectangle {
                        required property int index

                        readonly property int _item: chipRow._firstItem + index
                        readonly property bool _current: _item === control._currentItem
                        readonly property bool _done: _item < control._currentItem

                        Layout.fillWidth:       true
                        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.375
                        radius:                 ScreenTools.defaultFontPixelHeight * 0.375
                        color:                  _done ? Qt.alpha(qgcPal.accent, 0.18) : qgcPal.windowInset
                        gradient:               _current ? currentGradient : null

                        AccentGradient { id: currentGradient }

                        QGCLabel {
                            anchors.centerIn:   parent
                            text:               parent._item
                            color:              parent._current ? qgcPal.accentText : parent._done ? Qt.lighter(qgcPal.accent, 1.5) : qgcPal.textTertiary
                            font.family:        ScreenTools.numericFontFamily
                            font.weight:        Font.DemiBold
                            font.pointSize:     ScreenTools.smallFontPointSize * 0.85
                        }
                    }
                }
            }
        }
    }

    component KeyLabel: QGCLabel {
        color:          qgcPal.textSecondary
        font.pointSize: ScreenTools.smallFontPointSize
    }

    component ValueLabel: QGCLabel {
        Layout.fillWidth:       true
        horizontalAlignment:    Text.AlignRight
        font.family:            ScreenTools.numericFontFamily
        font.weight:            Font.DemiBold
    }

    component BigValue: Row {
        property string value
        property string unit

        spacing: ScreenTools.defaultFontPixelWidth * 0.4

        QGCLabel {
            id:             bigLabel
            text:           parent.value
            font.family:    ScreenTools.numericFontFamily
            font.weight:    Font.DemiBold
            font.pointSize: control._bigPointSize
            font.letterSpacing: -ScreenTools.defaultFontPixelWidth * 0.12
        }

        QGCLabel {
            anchors.baseline:   bigLabel.baseline
            text:               parent.unit
            color:              qgcPal.textSecondary
            font.pointSize:     ScreenTools.smallFontPointSize
        }
    }
}
