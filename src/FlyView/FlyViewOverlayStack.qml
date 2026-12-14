import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

/// Glass cards floating over the right of the Fly view map. Before arming: the pre-flight checks and the mission with
/// the weather ahead. Once armed: the battery with the time to return home, the flight values and the next waypoint.
/// The handle beside it folds the stack into a slim card of the main values.
Item {
    id: control

    property var missionController
    property var noFlyZones: null   ///< NoFlyZones of the map, for the nearest airport

    readonly property real expandedWidth:  ScreenTools.defaultFontPixelHeight * 18.75
    readonly property real collapsedWidth: ScreenTools.defaultFontPixelHeight * 6.5
    property bool collapsed: QGroundControl.loadBoolGlobalSetting(_collapsedKey, false)

    readonly property string _collapsedKey: "FlyViewOverlayCollapsed"
    property var    _vehicle:           QGroundControl.multiVehicleManager.activeVehicle
    readonly property bool _hasVehicle: !!_vehicle
    readonly property bool _armed:      _hasVehicle && _vehicle.armed
    readonly property bool _boat:       _hasVehicle && _vehicle.boat
    readonly property var  _battery:    _hasVehicle && _vehicle.batteries.count > 0 ? _vehicle.batteries.get(0) : null
    readonly property real _batteryPercent: _battery && !isNaN(_battery.percentRemaining.rawValue) ? _battery.percentRemaining.rawValue : NaN
    readonly property real _reservePercent: QGroundControl.settingsManager.appSettings.batteryPercentRemainingAnnounce.rawValue
    // The first visual item is the mission settings item, not a waypoint
    readonly property int  _missionItemCount: missionController ? Math.max(0, missionController.visualItems.count - 1) : 0
    readonly property int  _currentItem:      missionController ? missionController.currentMissionIndex : -1
    readonly property string _speedUnits:     QGroundControl.unitsConversion.appSettingsSpeedUnitsString
    readonly property real _padding:          ScreenTools.defaultFontPixelHeight
    readonly property real _cardRadius:       ScreenTools.defaultFontPixelHeight * 1.125
    readonly property real _bigPointSize:     ScreenTools.defaultFontPointSize * 1.75
    readonly property var  _closestVessel:    QGroundControl.aisVesselManager.enabled ? QGroundControl.aisVesselManager.closestAlert : null

    width:          collapsed ? collapsedWidth : expandedWidth
    implicitHeight: collapsed ? compactCard.implicitHeight : cards.implicitHeight

    onCollapsedChanged: QGroundControl.saveBoolGlobalSetting(_collapsedKey, collapsed)

    QGCPalette { id: qgcPal }

    // Learns the flight time on a full battery from each flight of the vehicle
    FlightTimeHistory {
        vehicle:        control._vehicle
        vehicleKind:    PreFlightVehicleKind.of(control._vehicle)
    }

    WeatherCheck {
        id:             weather
        vehicleKind:    PreFlightVehicleKind.of(control._vehicle)
        coordinate:     PreFlightVehicleKind.place(control._vehicle)
    }

    // The weather ahead is of the place the map shows, taken once the map stops moving so a pan asks only once
    property var _forecastPlace: QGroundControl.flightMapPosition

    Timer {
        id:         forecastPlaceTimer
        interval:   800
        onTriggered: control._forecastPlace = QGroundControl.flightMapPosition
    }

    Connections {
        target: QGroundControl
        function onFlightMapPositionChanged() { forecastPlaceTimer.restart() }
    }

    WeatherForecast {
        id:             forecast
        vehicleKind:    PreFlightVehicleKind.of(control._vehicle)
        coordinate:     control._forecastPlace
    }

    ReturnHomeCheck {
        id:             returnHome
        vehicle:        control._vehicle
        vehicleKind:    PreFlightVehicleKind.of(control._vehicle)
        windSpeed:      weather.valid ? weather.windSpeed : NaN
        windDirection:  weather.valid ? weather.windDirection : NaN
    }

    // The mission time in the wind, which the battery check is worked out with
    Binding {
        target:     control.missionController
        property:   "windSpeed"
        value:      weather.valid ? weather.windSpeed : 0
        when:       !!control.missionController
    }

    Binding {
        target:     control.missionController
        property:   "windDirection"
        value:      weather.valid ? weather.windDirection : 0
        when:       !!control.missionController
    }

    MissionEndurance {
        id:             endurance
        vehicleKind:    PreFlightVehicleKind.of(control._vehicle)
        missionTime:    control.missionController && control.missionController.windTooStrong ? Infinity
                        : (control.missionController ? control.missionController.missionTimeInWind : 0)
        batteryPercent: control._batteryPercent
    }

    function _minutes(seconds) {
        if (isNaN(seconds) || !isFinite(seconds)) {
            return "--"
        }
        const total = Math.max(0, Math.round(seconds))
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor((total % 3600) / 60)
        const rest = String(total % 60).padStart(2, "0")
        return hours > 0 ? hours + ":" + String(minutes).padStart(2, "0") + ":" + rest : minutes + ":" + rest
    }

    function _distance(meters) {
        if (isNaN(meters)) {
            return { value: "--", unit: "" }
        }
        const units = QGroundControl.unitsConversion.appSettingsHorizontalDistanceUnitsString
        const distance = QGroundControl.unitsConversion.metersToAppSettingsHorizontalDistanceUnits(meters)
        if (units === "m" && distance >= 1000) {
            return { value: (distance / 1000).toFixed(2), unit: qsTr("km") }
        }
        if (units === "ft" && distance >= 5280) {
            return { value: (distance / 5280).toFixed(2), unit: qsTr("mi") }
        }
        return { value: distance.toFixed(0), unit: units }
    }

    function _distanceText(meters) {
        const d = _distance(meters)
        return d.value + " " + d.unit
    }

    function _speed(metersSecond) {
        return isNaN(metersSecond) ? "--"
                                   : QGroundControl.unitsConversion.metersSecondToAppSettingsSpeedUnits(metersSecond).toFixed(1)
    }

    function _factText(fact, decimals) {
        return fact && !isNaN(fact.rawValue) ? fact.rawValue.toFixed(decimals) : "--"
    }

    function _signed(fact) {
        if (!fact || isNaN(fact.rawValue)) {
            return "--"
        }
        return (fact.rawValue > 0 ? "+" : fact.rawValue < 0 ? "−" : "") + Math.abs(fact.rawValue).toFixed(1)
    }

    function _degrees(fact) {
        return fact && !isNaN(fact.rawValue) ? Math.round(fact.rawValue).toString().padStart(3, "0") + "°" : "--"
    }

    function _compass(degrees) {
        const points = [qsTr("N"), qsTr("NE"), qsTr("E"), qsTr("SE"), qsTr("S"), qsTr("SW"), qsTr("W"), qsTr("NW")]
        return isNaN(degrees) ? "" : points[Math.round(degrees / 45) % 8]
    }

    // The nearest airport and whether it is farther than the distance kept from airports
    readonly property var _nearestAirport: {
        const place = PreFlightVehicleKind.place(control._vehicle)
        let nearest = null
        for (const zone of (control.noFlyZones ? control.noFlyZones.zones : [])) {
            const distance = place.distanceTo(zone.coordinate)
            if (!nearest || distance < nearest.distance) {
                nearest = { name: zone.name, distance: distance }
            }
        }
        return nearest
    }

    readonly property var _gpsLockNames: [qsTr("no GPS"), qsTr("no fix"), qsTr("2D"), qsTr("3D"), qsTr("DGPS"), qsTr("RTK float"), qsTr("RTK")]

    // The pre-flight rows: shown, ready, label and what was found
    readonly property var _checks: {
        const rows = []
        if (!control._hasVehicle) {
            return rows
        }
        if (weather.enabled) {
            rows.push({
                ok:     weather.passed,
                label:  qsTr("Weather"),
                value:  weather.valid ? qsTr("%1 %2 · %3").arg(_speed(weather.windSpeed)).arg(_speedUnits).arg(weather.description.toLowerCase())
                                      : (weather.loading ? qsTr("checking…") : qsTr("no data"))
            })
        }
        const lock = control._vehicle.gps.lock.rawValue
        const satellites = control._vehicle.gps.count.rawValue
        rows.push({
            ok:     lock >= 3,
            label:  qsTr("GPS"),
            value:  qsTr("%1 sats · %2").arg(isNaN(satellites) ? "--" : satellites)
                                        .arg(lock >= 0 && lock < _gpsLockNames.length ? _gpsLockNames[lock] : "--")
        })
        rows.push({
            ok:     !isNaN(control._batteryPercent) && control._batteryPercent > control._reservePercent,
            label:  qsTr("Battery"),
            value:  control._battery ? qsTr("%1% · %2 V").arg(isNaN(control._batteryPercent) ? "--" : Math.round(control._batteryPercent))
                                                          .arg(_factText(control._battery.voltage, 1))
                                     : "--"
        })
        if (control._missionItemCount > 0) {
            rows.push({
                ok:     endurance.passed,
                label:  qsTr("Battery lasts"),
                value:  qsTr("%1 of %2").arg(_minutes(control.missionController.missionTimeInWind)).arg(_minutes(endurance.availableTime))
            })
        }
        const airports = control.noFlyZones
        if (airports && airports.enabled) {
            const nearest = control._nearestAirport
            rows.push({
                // Not ready until the airports nearby are known
                ok:     nearest ? nearest.distance >= airports.radius : (!airports.loading && airports.errorString === ""),
                label:  airports.kind === NoFlyZones.Seaports ? qsTr("Seaport") : qsTr("Airport"),
                value:  nearest ? qsTr("%1 · keep %2").arg(_distanceText(nearest.distance)).arg(_distanceText(airports.radius))
                                : (airports.loading ? qsTr("checking…") : (airports.errorString !== "" ? qsTr("no data") : qsTr("none near")))
            })
        }
        return rows
    }

    readonly property int _readyCount: _checks.filter(row => row.ok).length

    // Folds the stack into the slim card, or opens it again
    GlassPanel {
        objectName:     "flyOverlay_collapseHandle"
        x:              -width - ScreenTools.defaultFontPixelHeight * 0.375
        y:              ScreenTools.defaultFontPixelHeight * 0.75
        width:          ScreenTools.defaultFontPixelHeight * 1.5
        height:         ScreenTools.defaultFontPixelHeight * 2.75
        radius:         ScreenTools.defaultFontPixelHeight * 0.55
        strong:         true

        QGCLabel {
            anchors.centerIn:   parent
            text:               control.collapsed ? "‹" : "›"
            color:              qgcPal.textSecondary
            font.pointSize:     ScreenTools.defaultFontPointSize * 1.3
        }

        QGCMouseArea {
            anchors.fill:   parent
            onClicked:      control.collapsed = !control.collapsed
        }
    }

    ColumnLayout {
        id:         cards
        width:      parent.width
        spacing:    ScreenTools.defaultFontPixelHeight * 0.625
        visible:    !control.collapsed

        // ---- A ship coming close, first while it lasts ----

        OverlayCard {
            objectName: "flyTelemetry_vessel"
            visible:    !!control._closestVessel
            title:      qsTr("Vessel close")
            detail:     QGroundControl.aisVesselManager.alertCount > 1 ? qsTr("%1 alerts").arg(QGroundControl.aisVesselManager.alertCount) : ""
            detailColor: qgcPal.errorText

            RowLayout {
                Layout.fillWidth: true

                QGCLabel {
                    text:           control._closestVessel ? control._closestVessel.label : ""
                    font.weight:    Font.DemiBold
                    color:          qgcPal.errorText
                    elide:          Text.ElideRight
                    Layout.fillWidth: true
                }

                QGCLabel {
                    text:           control._closestVessel ? control._closestVessel.typeText : ""
                    color:          qgcPal.textSecondary
                    font.pointSize: ScreenTools.smallFontPointSize
                }
            }

            GridLayout {
                Layout.fillWidth:   true
                columns:            2
                columnSpacing:      ScreenTools.defaultFontPixelHeight
                rowSpacing:         ScreenTools.defaultFontPixelHeight * 0.5

                Stat {
                    label:      qsTr("Closest")
                    value:      control._closestVessel ? control._distance(control._closestVessel.cpaDistance).value : "--"
                    unit:       control._closestVessel ? control._distance(control._closestVessel.cpaDistance).unit : ""
                    small:      true
                    valueColor: qgcPal.errorText
                }
                Stat {
                    label:  qsTr("In")
                    value:  control._closestVessel ? (control._closestVessel.cpaTime < 1 ? qsTr("now") : control._minutes(control._closestVessel.cpaTime)) : "--"
                    small:  true
                }
                Stat {
                    label:  qsTr("Range")
                    value:  control._closestVessel ? control._distance(control._closestVessel.range).value : "--"
                    unit:   control._closestVessel ? control._distance(control._closestVessel.range).unit : ""
                    small:  true
                }
                Stat {
                    label:  qsTr("Speed")
                    value:  control._closestVessel && !isNaN(control._closestVessel.speed) ? (control._closestVessel.speed * 1.943844).toFixed(1) : "--"
                    unit:   qsTr("kn")
                    small:  true
                }
            }
        }

        // ---- Before arming ----

        OverlayCard {
            objectName: "flyTelemetry_preflight"
            visible:    !control._armed
            title:      qsTr("Pre-flight")
            detail:     control._hasVehicle ? qsTr("%1 of %2 ready").arg(control._readyCount).arg(control._checks.length) : ""
            detailColor: control._readyCount === control._checks.length ? qgcPal.successText : qgcPal.warningText

            QGCLabel {
                Layout.fillWidth:   true
                visible:            !control._hasVehicle
                text:               qsTr("Connect a vehicle to check it before flight.")
                color:              qgcPal.textSecondary
                wrapMode:           Text.WordWrap
                font.pointSize:     ScreenTools.smallFontPointSize
            }

            Repeater {
                model: control._checks

                CheckRow {
                    required property var modelData
                    required property int index

                    first:  index === 0
                    ok:     modelData.ok
                    label:  modelData.label
                    value:  modelData.value
                }
            }
        }

        OverlayCard {
            objectName: "flyTelemetry_mission"
            visible:    !control._armed && (control._missionItemCount > 0 || (forecast.enabled && forecast.hours.length > 0))
            title:      control._missionItemCount > 0 ? qsTr("Mission") : qsTr("Weather ahead")
            detail:     control._missionItemCount > 0 ? qsTr("%1 waypoints").arg(control._missionItemCount)
                                                          : (forecast.loading ? qsTr("updating…") : qsTr("at map center"))

            GridLayout {
                Layout.fillWidth:   true
                columns:            2
                columnSpacing:      ScreenTools.defaultFontPixelHeight
                rowSpacing:         ScreenTools.defaultFontPixelHeight * 0.5
                visible:            control._missionItemCount > 0

                Stat {
                    label:  qsTr("Distance")
                    value:  control.missionController ? control._distance(control.missionController.missionTotalDistance).value : "--"
                    unit:   control.missionController ? control._distance(control.missionController.missionTotalDistance).unit : ""
                    small:  true
                }
                Stat {
                    label:  qsTr("Time in wind")
                    value:  control.missionController && control.missionController.windTooStrong ? qsTr("too windy")
                            : control._minutes(control.missionController ? control.missionController.missionTimeInWind : NaN)
                    small:  true
                }
            }

            QGCLabel {
                Layout.topMargin:   control._missionItemCount > 0 ? ScreenTools.defaultFontPixelHeight * 0.25 : 0
                // Under a mission the card title no longer says where the forecast is for
                text:               control._missionItemCount > 0 ? qsTr("NEXT %1 H · MAP CENTER").arg(forecast.hours.length)
                                                                  : qsTr("NEXT %1 H").arg(forecast.hours.length)
                color:              qgcPal.textSecondary
                font.pointSize:     ScreenTools.smallFontPointSize * 0.9
                font.letterSpacing: 0.6
                visible:            forecast.enabled && forecast.hours.length > 0
            }

            Row {
                Layout.fillWidth:   true
                spacing:            ScreenTools.defaultFontPixelHeight * 0.19
                visible:            forecast.enabled && forecast.hours.length > 0

                Repeater {
                    model: forecast.hours

                    Rectangle {
                        required property var modelData

                        width:  (parent.width - parent.spacing * (forecast.hours.length - 1)) / Math.max(1, forecast.hours.length)
                        height: ScreenTools.defaultFontPixelHeight * 0.5
                        radius: height * 0.4
                        color:  modelData.ok ? qgcPal.successText : qgcPal.errorText
                    }
                }
            }

            QGCLabel {
                Layout.fillWidth:   true
                visible:            forecast.enabled && forecast.hours.length > 0
                color:              qgcPal.textSecondary
                font.pointSize:     ScreenTools.smallFontPointSize
                wrapMode:           Text.WordWrap
                text: {
                    const hours = forecast.hours
                    const start = forecast.windowStart
                    const end = forecast.windowEnd
                    if (start < 0) {
                        return qsTr("No good hour to fly in the next %1 hours").arg(hours.length)
                    }
                    const until = end < hours.length ? qsTr("until %1").arg(Qt.formatTime(hours[end].time, "HH:mm"))
                                                     : qsTr("for the next %1 hours").arg(hours.length - start)
                    return start === 0 ? qsTr("Good to fly now, %1").arg(until)
                                       : qsTr("Good to fly from %1, %2").arg(Qt.formatTime(hours[start].time, "HH:mm")).arg(until)
                }
            }
        }

        // ---- Armed ----

        OverlayCard {
            objectName: "flyTelemetry_battery"
            visible:    control._armed
            title:      qsTr("Battery")
            detail:     control._battery ? qsTr("%1% · %2 V").arg(isNaN(control._batteryPercent) ? "--" : Math.round(control._batteryPercent))
                                                            .arg(control._factText(control._battery.voltage, 1))
                                         : "--"
            detailColor: isNaN(control._batteryPercent) ? qgcPal.textSecondary
                         : (control._batteryPercent <= control._reservePercent ? qgcPal.errorText
                         : (control._batteryPercent <= control._reservePercent + 15 ? qgcPal.warningText : qgcPal.successText))

            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 0.375
                radius:                 height / 2
                color:                  Qt.alpha(qgcPal.textPrimary, 0.08)

                Rectangle {
                    width:  parent.width * (isNaN(control._batteryPercent) ? 0 : Math.min(1, control._batteryPercent / 100))
                    height: parent.height
                    radius: height / 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: qgcPal.successText }
                        GradientStop { position: 1; color: qgcPal.accentAlt }
                    }
                }
            }

            // Whether the battery still takes the vehicle home
            Rectangle {
                objectName:             "flyTelemetry_returnHome"
                Layout.fillWidth:       true
                Layout.topMargin:       ScreenTools.defaultFontPixelHeight * 0.25
                Layout.preferredHeight: returnHomeRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.1
                radius:                 ScreenTools.defaultFontPixelHeight * 0.75
                visible:                returnHome.active
                color:                  Qt.alpha(_levelColor, 0.1)
                border.color:           Qt.alpha(_levelColor, 0.32)

                readonly property color _levelColor: returnHome.level === ReturnHomeCheck.LevelNow ? qgcPal.errorText
                                                     : (returnHome.level === ReturnHomeCheck.LevelSoon ? qgcPal.warningText : qgcPal.successText)

                RowLayout {
                    id:                     returnHomeRow
                    anchors.left:           parent.left
                    anchors.right:          parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins:        ScreenTools.defaultFontPixelHeight * 0.7

                    QGCLabel {
                        text:           returnHome.level === ReturnHomeCheck.LevelNow ? qsTr("Return home now")
                                        : (returnHome.level === ReturnHomeCheck.LevelSoon ? qsTr("Return home soon") : qsTr("Return home"))
                        font.pointSize: ScreenTools.smallFontPointSize * 1.1
                    }

                    Item { Layout.fillWidth: true }

                    QGCLabel {
                        text:           isFinite(returnHome.timeToHome)
                                        ? qsTr("%1 · %2 spare").arg(control._minutes(returnHome.timeToHome))
                                                               .arg(control._minutes(Math.max(0, returnHome.timeLeft - returnHome.timeToHome)))
                                        : qsTr("too windy")
                        color:          parent.parent._levelColor
                        font.family:    ScreenTools.numericFontFamily
                        font.weight:    Font.DemiBold
                        font.pointSize: ScreenTools.smallFontPointSize * 1.1
                    }
                }
            }
        }

        OverlayCard {
            objectName: "flyTelemetry_flight"
            visible:    control._armed
            title:      qsTr("Flight")
            detail:     control._hasVehicle ? qsTr("P %1° · R %2°").arg(control._signed(control._vehicle.pitch)).arg(control._signed(control._vehicle.roll)) : ""

            GridLayout {
                Layout.fillWidth:   true
                columns:            2
                columnSpacing:      ScreenTools.defaultFontPixelHeight
                rowSpacing:         ScreenTools.defaultFontPixelHeight * 0.6

                Stat {
                    label:  control._boat ? qsTr("Heading") : qsTr("Altitude")
                    value:  control._boat ? control._degrees(control._vehicle.heading)
                                          : (control._hasVehicle ? control._factText(control._vehicle.altitudeRelative, 1) : "--")
                    unit:   control._boat || !control._hasVehicle ? "" : control._vehicle.altitudeRelative.units
                }
                Stat {
                    label:  qsTr("Speed")
                    value:  !control._hasVehicle || isNaN(control._vehicle.groundSpeed.rawValue) ? "--"
                            : (control._boat ? (control._vehicle.groundSpeed.rawValue * 1.943844).toFixed(1)
                                             : control._speed(control._vehicle.groundSpeed.rawValue))
                    unit:   control._boat ? qsTr("kn") : control._speedUnits
                }
                Stat {
                    label:      control._boat ? qsTr("Course") : qsTr("Climb")
                    value:      control._boat ? control._degrees(control._vehicle.gps.courseOverGround)
                                              : (control._hasVehicle ? control._signed(control._vehicle.climbRate) : "--")
                    unit:       control._boat || !control._hasVehicle ? "" : control._vehicle.climbRate.units
                    small:      true
                    valueColor: !control._boat && control._hasVehicle && control._vehicle.climbRate.rawValue > 0.05 ? qgcPal.successText
                                : (!control._boat && control._hasVehicle && control._vehicle.climbRate.rawValue < -0.05 ? qgcPal.warningText : qgcPal.textPrimary)
                }
                Stat {
                    label:  qsTr("From home")
                    value:  control._hasVehicle ? control._distance(control._vehicle.distanceToHome.rawValue).value : "--"
                    unit:   control._hasVehicle ? control._distance(control._vehicle.distanceToHome.rawValue).unit : ""
                    small:  true
                }
            }
        }

        OverlayCard {
            objectName: "flyTelemetry_waypoint"
            visible:    control._armed && control._missionItemCount > 0 && control._currentItem > 0
            title:      qsTr("Waypoint %1").arg(control._currentItem)
            detail: {
                if (!control._hasVehicle || isNaN(control._vehicle.distanceToNextWP.rawValue)) {
                    return ""
                }
                const distance = control._vehicle.distanceToNextWP.rawValue
                const speed = control._vehicle.groundSpeed.rawValue
                const eta = speed > 0.5 ? " · " + control._minutes(distance / speed) : ""
                return control._distanceText(distance) + eta
            }

            Row {
                Layout.fillWidth:   true
                spacing:            ScreenTools.defaultFontPixelHeight * 0.25

                // At most twelve segments, keeping the current waypoint in view
                readonly property int _count: Math.min(12, control._missionItemCount)
                readonly property int _first: Math.max(1, Math.min(control._currentItem - 5, control._missionItemCount - 11))

                Repeater {
                    model: parent._count

                    Rectangle {
                        required property int index

                        readonly property int _item: parent._first + index

                        width:  (parent.width - parent.spacing * (parent._count - 1)) / Math.max(1, parent._count)
                        height: ScreenTools.defaultFontPixelHeight * 0.3
                        radius: height / 2
                        color:  _item < control._currentItem ? qgcPal.accent
                                : (_item === control._currentItem ? qgcPal.accentAlt : Qt.alpha(qgcPal.textPrimary, 0.14))
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true

                QGCLabel {
                    text: {
                        const wind = control._hasVehicle && !isNaN(control._vehicle.wind.speed.rawValue) && control._vehicle.wind.speed.rawValue > 0
                                     ? { speed: control._vehicle.wind.speed.rawValue, direction: control._vehicle.wind.direction.rawValue }
                                     : (weather.valid ? { speed: weather.windSpeed, direction: weather.windDirection } : null)
                        return wind ? qsTr("Wind %1 %2 %3").arg(control._speed(wind.speed)).arg(control._speedUnits).arg(control._compass(wind.direction)) : ""
                    }
                    color:          qgcPal.textSecondary
                    font.pointSize: ScreenTools.smallFontPointSize
                }

                Item { Layout.fillWidth: true }

                QGCLabel {
                    text:           qsTr("%1 of %2").arg(control._currentItem).arg(control._missionItemCount)
                    color:          qgcPal.textSecondary
                    font.family:    ScreenTools.numericFontFamily
                    font.pointSize: ScreenTools.smallFontPointSize
                }
            }
        }
    }

    // Folded: the values that matter at a glance
    OverlayCard {
        id:         compactCard
        objectName: "flyTelemetry_compact"
        width:      parent.width
        visible:    control.collapsed

        Stat {
            label:  control._boat ? qsTr("Heading") : qsTr("Alt")
            value:  control._boat ? control._degrees(control._vehicle.heading)
                                  : (control._hasVehicle ? control._factText(control._vehicle.altitudeRelative, 1) : "--")
            small:  true
        }
        Stat {
            label:  qsTr("Speed")
            value:  control._hasVehicle ? control._speed(control._vehicle.groundSpeed.rawValue) : "--"
            small:  true
        }
        Stat {
            label:      qsTr("Battery")
            value:      isNaN(control._batteryPercent) ? "--" : Math.round(control._batteryPercent) + "%"
            small:      true
            valueColor: !isNaN(control._batteryPercent) && control._batteryPercent <= control._reservePercent ? qgcPal.errorText : qgcPal.successText
        }
        Stat {
            label:      qsTr("Home in")
            value:      returnHome.active ? control._minutes(returnHome.timeToHome) : "--"
            small:      true
            valueColor: returnHome.level === ReturnHomeCheck.LevelOk ? qgcPal.textPrimary : qgcPal.warningText
        }
    }

    /// A glass card with a title row: the title on the left, a detail on the right
    component OverlayCard: Item {
        id: card

        property string title
        property string detail
        property color  detailColor: qgcPal.textSecondary

        default property alias cardContent: cardColumn.data

        Layout.fillWidth:   true
        implicitHeight:     cardColumn.implicitHeight + control._padding * 1.75

        GlassPanel {
            anchors.fill:   parent
            radius:         control._cardRadius
        }

        ColumnLayout {
            id:                 cardColumn
            anchors.left:       parent.left
            anchors.right:      parent.right
            anchors.top:        parent.top
            anchors.leftMargin: control._padding
            anchors.rightMargin: control._padding
            anchors.topMargin:  control._padding * 0.875
            spacing:            ScreenTools.defaultFontPixelHeight * 0.5

            RowLayout {
                Layout.fillWidth:       true
                Layout.bottomMargin:    ScreenTools.defaultFontPixelHeight * 0.125
                visible:                card.title !== "" || card.detail !== ""

                QGCLabel {
                    text:           card.title
                    font.weight:    Font.DemiBold
                    font.pointSize: ScreenTools.smallFontPointSize * 1.05
                }

                Item { Layout.fillWidth: true }

                QGCLabel {
                    text:           card.detail
                    color:          card.detailColor
                    font.family:    ScreenTools.numericFontFamily
                    font.weight:    Font.DemiBold
                    font.pointSize: ScreenTools.smallFontPointSize
                }
            }
        }
    }

    /// One pre-flight check: a green tick or an amber mark, its name and what was found
    component CheckRow: ColumnLayout {
        property bool   first
        property bool   ok
        property string label
        property string value

        Layout.fillWidth:   true
        spacing:            ScreenTools.defaultFontPixelHeight * 0.375

        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: 1
            color:                  qgcPal.glassBorder
            visible:                !parent.first
        }

        RowLayout {
            Layout.fillWidth:   true
            spacing:            ScreenTools.defaultFontPixelWidth

            Rectangle {
                Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.1
                Layout.preferredHeight: Layout.preferredWidth
                radius:                 width / 2
                color:                  parent.parent.ok ? qgcPal.successText : qgcPal.warningText

                QGCLabel {
                    anchors.centerIn:   parent
                    text:               parent.parent.parent.ok ? "✓" : "!"
                    color:              "#06281c"
                    font.weight:        Font.Bold
                    font.pointSize:     ScreenTools.smallFontPointSize * 0.85
                }
            }

            QGCLabel {
                text:           parent.parent.label
                font.pointSize: ScreenTools.smallFontPointSize * 1.1
            }

            Item { Layout.fillWidth: true }

            QGCLabel {
                text:           parent.parent.value
                color:          parent.parent.ok ? qgcPal.textSecondary : qgcPal.warningText
                font.family:    ScreenTools.numericFontFamily
                font.pointSize: ScreenTools.smallFontPointSize
                elide:          Text.ElideLeft
                Layout.maximumWidth: control.expandedWidth * 0.55
            }
        }
    }

    /// A value under its name, with its unit beside it
    component Stat: Column {
        property string label
        property string value
        property string unit
        property bool   small: false
        property color  valueColor: qgcPal.textPrimary

        Layout.fillWidth:   true
        spacing:            ScreenTools.defaultFontPixelHeight * 0.1

        QGCLabel {
            text:               parent.label.toUpperCase()
            color:              qgcPal.textSecondary
            font.pointSize:     ScreenTools.smallFontPointSize * 0.85
            font.letterSpacing: 0.6
        }

        Row {
            spacing: ScreenTools.defaultFontPixelWidth * 0.35

            QGCLabel {
                id:                 statValue
                text:               parent.parent.value
                color:              parent.parent.valueColor
                font.family:        ScreenTools.numericFontFamily
                font.weight:        Font.DemiBold
                font.pointSize:     parent.parent.small ? control._bigPointSize * 0.82 : control._bigPointSize
                font.letterSpacing: -ScreenTools.defaultFontPixelWidth * 0.08
            }

            QGCLabel {
                anchors.baseline:   statValue.baseline
                text:               parent.parent.unit
                color:              qgcPal.textSecondary
                font.pointSize:     ScreenTools.smallFontPointSize * 0.9
                visible:            text !== ""
            }
        }
    }
}
