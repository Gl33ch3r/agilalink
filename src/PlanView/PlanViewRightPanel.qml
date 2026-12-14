import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

/// Mission tile beside the Plan view map: plan name and totals, the tabbed plan editor, then the file and vehicle
/// actions. Slides off the right edge when closed so the map can use the width.
Item {
    required property var editorMap
    required property var planMasterController
    property var noFlyZones: null   ///< NoFlyZones checking the mission against the airports

    signal editingLayerChangeRequested(int layer)
    signal toolbarButtonClicked()

    id: root

    objectName: "planView_rightPanel"

    /// Width of the open/close button which hangs off the left edge of the panel
    readonly property real toggleWidth: panelOpenCloseButton.width
    readonly property bool isOpen:      panelOpenCloseButton._expanded

    property real _toolsMargin:         ScreenTools.defaultFontPixelWidth * 0.75
    property var  _missionController:   planMasterController.missionController
    property real _controllerProgressPct: _missionController.progressPct
    readonly property real _padding:    ScreenTools.defaultFontPixelHeight * 1.125
    // The plan name and totals give way to the editor when the panel is short
    readonly property bool _showHeader: height >= ScreenTools.defaultFontPixelHeight * 40

    function _openPanel() {
        root.anchors.left = undefined
        root.anchors.right = root.parent.right
    }

    function _closePanel() {
        root.anchors.right = undefined
        root.anchors.left = root.parent.right
    }

    function _formatTime(totalSeconds) {
        if (!totalSeconds) {
            return "0:00"
        }
        const hours = Math.floor(totalSeconds / 3600)
        const minutes = Math.floor((totalSeconds % 3600) / 60)
        const seconds = String(Math.floor(totalSeconds % 60)).padStart(2, "0")
        return hours > 0 ? hours + ":" + String(minutes).padStart(2, "0") + ":" + seconds : minutes + ":" + seconds
    }

    QGCPalette { id: qgcPal }

    readonly property var _planVehicle: planMasterController.controllerVehicle
    readonly property var _batteryGroup: _planVehicle && !_planVehicle.isOfflineEditingVehicle && _planVehicle.batteries.count
                                         ? _planVehicle.batteries.get(0) : null
    readonly property var _speedUnits: QGroundControl.unitsConversion.appSettingsSpeedUnitsString
    readonly property bool _windKnown: planWeather.enabled && planWeather.valid

    // The wind at the plan, which the mission time in wind and the battery check are worked out with
    WeatherCheck {
        id:             planWeather
        vehicleKind:    PreFlightVehicleKind.of(root._planVehicle)
        coordinate:     root._missionController.plannedHomePosition.isValid ? root._missionController.plannedHomePosition
                                                                             : QGroundControl.flightMapPosition
    }

    Binding {
        target:     root._missionController
        property:   "windSpeed"
        value:      root._windKnown ? planWeather.windSpeed : 0
    }

    Binding {
        target:     root._missionController
        property:   "windDirection"
        value:      root._windKnown ? planWeather.windDirection : 0
    }

    MissionEndurance {
        id:             endurance
        vehicleKind:    PreFlightVehicleKind.of(root._planVehicle)
        missionTime:    root._missionController.windTooStrong ? Infinity : root._missionController.missionTimeInWind
        batteryPercent: root._batteryGroup && !isNaN(root._batteryGroup.percentRemaining.rawValue)
                        ? root._batteryGroup.percentRemaining.rawValue : NaN
    }

    WeatherForecast {
        id:             forecast
        vehicleKind:    PreFlightVehicleKind.of(root._planVehicle)
        coordinate:     planWeather.coordinate
    }

    FlightTimeHistory {
        id:             flightHistory
        vehicleKind:    PreFlightVehicleKind.of(root._planVehicle)
    }

    function _hourText(time) {
        return Qt.formatTime(time, "HH:mm")
    }

    function _forecastText() {
        const start = forecast.windowStart
        const end = forecast.windowEnd
        const hours = forecast.hours
        if (start < 0) {
            return qsTr("No good hour to fly in the next %1 hours").arg(hours.length)
        }
        const until = end < hours.length ? qsTr("until %1").arg(_hourText(hours[end].time))
                                         : qsTr("for the next %1 hours").arg(hours.length - start)
        return start === 0 ? qsTr("Good to fly now, %1").arg(until)
                           : qsTr("Good to fly from %1, %2").arg(_hourText(hours[start].time)).arg(until)
    }

    function _batteryCheckText() {
        const wind = _windKnown ? qsTr("in %1 %2 wind").arg(QGroundControl.unitsConversion.metersSecondToAppSettingsSpeedUnits(
                                                               planWeather.windSpeed).toFixed(0)).arg(_speedUnits)
                                : qsTr("in still air")
        if (_missionController.windTooStrong) {
            return qsTr("The wind is too strong to fly every leg")
        }
        const needs = _formatTime(_missionController.missionTimeInWind)
        const has = _formatTime(endurance.availableTime)
        if (endurance.passed) {
            return qsTr("Battery lasts: the mission takes %1 %2, the battery gives %3").arg(needs).arg(wind).arg(has)
        }
        return endurance.batteriesNeeded > 1
               ? qsTr("Not enough battery: the mission takes %1 %2, the battery gives %3 (%4 batteries)")
                 .arg(needs).arg(wind).arg(has).arg(endurance.batteriesNeeded)
               : qsTr("Not enough battery: the mission takes %1 %2, the battery gives %3").arg(needs).arg(wind).arg(has)
    }

    // Airport distances are kilometers or miles apart
    function _distanceText(meters) {
        const units = QGroundControl.unitsConversion.appSettingsHorizontalDistanceUnitsString
        const distance = QGroundControl.unitsConversion.metersToAppSettingsHorizontalDistanceUnits(meters)
        if (units === "m" && distance >= 1000) {
            return qsTr("%1 km").arg((distance / 1000).toFixed(1))
        }
        if (units === "ft" && distance >= 5280) {
            return qsTr("%1 mi").arg((distance / 5280).toFixed(1))
        }
        return distance.toFixed(0) + " " + units
    }

    function _editPlanName() {
        planNameField.text = planMasterController.currentPlanFileName
        planNameField.visible = true
        planNameField.forceActiveFocus()
        planNameField.selectAll()
    }

    function _airportName(zone) {
        return zone.code !== "" && zone.code !== zone.name ? qsTr("%1 (%2)").arg(zone.name).arg(zone.code) : zone.name
    }

    // Open/Close panel
    Item {
        id:                     panelOpenCloseButton
        objectName:             "planView_rightPanelToggle"
        anchors.right:          parent.left
        anchors.rightMargin:    ScreenTools.defaultFontPixelHeight * 0.75
        anchors.bottom:         parent.bottom
        anchors.bottomMargin:   root._padding
        width:                  toggleButtonRect.width
        height:                 toggleButtonRect.height

        property bool _expanded: root.anchors.right == root.parent.right

        GlassPanel {
            id:         toggleButtonRect
            width:      ScreenTools.defaultFontPixelHeight * 2.25
            height:     width
            radius:     ScreenTools.defaultFontPixelHeight * 0.625
            strong:     true

            QGCColoredImage {
                anchors.centerIn:   parent
                width:              parent.width * 0.45
                height:             width
                sourceSize.height:  height
                source:             "/qmlimages/ChevronRight.svg"
                rotation:           panelOpenCloseButton._expanded ? 0 : 180
                color:              qgcPal.textPrimary
            }
        }

        QGCMouseArea {
            anchors.fill: parent

            onClicked: {
                if (panelOpenCloseButton._expanded) {
                    root._closePanel()
                } else {
                    root._openPanel()
                }
            }
        }
    }

    Rectangle {
        id:             tile
        anchors.fill:   parent
        radius:         ScreenTools.defaultFontPixelHeight * 1.125
        color:          qgcPal.windowPanel
        border.color:   qgcPal.borderSubtle

        DeadMouseArea {
            anchors.fill:   parent
        }

        // Mission sync progress along the top edge
        Rectangle {
            x:          tile.radius
            width:      (tile.width - tile.radius * 2) * root._controllerProgressPct
            height:     ScreenTools.defaultFontPixelHeight * 0.15
            radius:     height / 2
            visible:    root._controllerProgressPct > 0 && root._controllerProgressPct < 1
            gradient:   AccentGradient { }
        }

        ColumnLayout {
            anchors.fill:       parent
            anchors.topMargin:  1
            anchors.bottomMargin: 1
            spacing:            0

            // Plan name and mission totals
            ColumnLayout {
                Layout.fillWidth:   true
                Layout.margins:     root._padding
                spacing:            ScreenTools.defaultFontPixelHeight * 0.25
                visible:            root._showHeader

                QGCLabel {
                    text:           planMasterController.dirtyForSave ? qsTr("Mission · unsaved") : qsTr("Mission")
                    color:          qgcPal.textSecondary
                    font.pointSize: ScreenTools.smallFontPointSize
                    font.weight:    Font.Medium
                }

                // The plan's name: click it to rename the plan, or to name and save an untitled one
                RowLayout {
                    Layout.fillWidth:   true
                    spacing:            ScreenTools.defaultFontPixelWidth * 0.75
                    visible:            !planNameField.visible

                    QGCLabel {
                        id:                 planNameLabel
                        objectName:         "planView_planName"
                        Layout.fillWidth:   true
                        text:               planMasterController.currentPlanFileName !== "" ? planMasterController.currentPlanFileName
                                                                                            : qsTr("Untitled plan")
                        font.pointSize:     ScreenTools.defaultFontPointSize * 1.2
                        font.weight:        Font.DemiBold
                        elide:              Text.ElideRight

                        MouseArea {
                            anchors.fill:   parent
                            cursorShape:    Qt.IBeamCursor
                            onClicked:      root._editPlanName()
                        }
                    }

                    QGCLabel {
                        objectName:     "planView_renameButton"
                        text:           "✎"
                        color:          renameMouseArea.containsMouse ? qgcPal.textPrimary : qgcPal.textSecondary
                        font.pointSize: ScreenTools.defaultFontPointSize * 1.1

                        MouseArea {
                            id:             renameMouseArea
                            anchors.fill:   parent
                            anchors.margins: -ScreenTools.defaultFontPixelWidth * 0.5
                            hoverEnabled:   true
                            cursorShape:    Qt.PointingHandCursor
                            onClicked:      root._editPlanName()
                        }
                    }
                }

                QGCTextField {
                    id:                 planNameField
                    objectName:         "planView_planNameField"
                    Layout.fillWidth:   true
                    visible:            false
                    placeholderText:    qsTr("Plan name")
                    font.pointSize:     ScreenTools.defaultFontPointSize * 1.2

                    property bool _finishing: false

                    function finish(accept) {
                        if (_finishing || !visible) {
                            return
                        }
                        _finishing = true
                        // A name that can't be used keeps the field open, with the reason shown to the user
                        if (!accept || planMasterController.renamePlan(text)) {
                            visible = false
                        } else {
                            forceActiveFocus()
                        }
                        _finishing = false
                    }

                    onAccepted:             finish(true)
                    onActiveFocusChanged:   if (!activeFocus) { finish(true) }
                    Keys.onEscapePressed:   finish(false)
                }

                RowLayout {
                    Layout.fillWidth:   true
                    Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.6
                    spacing:            ScreenTools.defaultFontPixelHeight * 0.5

                    StatBox {
                        label: qsTr("Distance")
                        value: QGroundControl.unitsConversion.metersToAppSettingsHorizontalDistanceUnitsString(
                                   root._missionController.missionTotalDistance)
                    }
                    StatBox {
                        label: qsTr("Duration")
                        value: root._formatTime(root._missionController.missionTime)
                    }
                    StatBox {
                        label: qsTr("Batteries")
                        value: root._missionController.batteriesRequired >= 0 ? String(root._missionController.batteriesRequired)
                                                                              : endurance.batteriesNeeded > 0 ? String(endurance.batteriesNeeded)
                                                                                                              : "--"
                    }
                }

                CheckRow {
                    objectName: "planView_batteryCheck"
                    visible:    root._missionController.missionTime > 0
                    ok:         endurance.passed
                    text:       root._batteryCheckText()
                }

                // The flight time learned from past flights, when it differs from the one set
                RowLayout {
                    objectName:         "planView_learnedFlightTime"
                    Layout.fillWidth:   true
                    visible:            flightHistory.flightCount > 0
                    spacing:            ScreenTools.defaultFontPixelWidth

                    readonly property int _learnedMinutes: Math.round(flightHistory.learnedEndurance / 60)

                    QGCLabel {
                        Layout.fillWidth:   true
                        wrapMode:           Text.WordWrap
                        font.pointSize:     ScreenTools.smallFontPointSize
                        color:              qgcPal.textSecondary
                        text: {
                            let line = qsTr("Your last %1 flights show %2 min on a full battery")
                                       .arg(Math.min(flightHistory.flightCount, 5)).arg(parent._learnedMinutes)
                            if (flightHistory.trendPercent <= -10) {
                                line += qsTr(", %1% less than your first flights: the batteries may be wearing out")
                                        .arg(Math.round(-flightHistory.trendPercent))
                            }
                            return line
                        }
                    }

                    QGCButton {
                        text:       qsTr("Use")
                        visible:    parent._learnedMinutes !== Math.round(endurance.enduranceTime / 60)
                        onClicked:  flightHistory.applyToSettings()
                    }
                }

                // The next hours of weather at the plan, green where they are good to fly
                ColumnLayout {
                    objectName:         "planView_forecast"
                    Layout.fillWidth:   true
                    Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.25
                    visible:            forecast.enabled && forecast.hours.length > 0
                    spacing:            ScreenTools.defaultFontPixelHeight * 0.2

                    QGCLabel {
                        Layout.fillWidth:   true
                        wrapMode:           Text.WordWrap
                        font.pointSize:     ScreenTools.smallFontPointSize
                        text:               root._forecastText()
                    }

                    Row {
                        Layout.fillWidth:   true
                        spacing:            2

                        Repeater {
                            model: forecast.hours

                            Column {
                                required property var modelData
                                required property int index

                                width:      (parent.width - parent.spacing * (forecast.hours.length - 1)) / forecast.hours.length
                                spacing:    1

                                Rectangle {
                                    width:  parent.width
                                    height: ScreenTools.defaultFontPixelHeight * 0.6
                                    radius: 2
                                    color:  modelData.ok ? qgcPal.colorGreen : qgcPal.colorRed
                                    opacity: 0.85
                                }

                                QGCLabel {
                                    width:                  parent.width
                                    horizontalAlignment:    Text.AlignHCenter
                                    font.pointSize:         ScreenTools.smallFontPointSize * 0.8
                                    color:                  qgcPal.textSecondary
                                    // Every third hour, so the labels fit
                                    text:                   index % 3 === 0 ? Qt.formatTime(modelData.time, "HH") : ""
                                }
                            }
                        }
                    }
                }

                CheckRow {
                    objectName: "planView_airportCheck"
                    visible:    !!root.noFlyZones && root.noFlyZones.enabled && root._missionController.visualItems.count > 1
                                && root.noFlyZones.conflicts.length === 0
                    ok:         true
                    text: {
                        const seaports = !!root.noFlyZones && root.noFlyZones.kind === NoFlyZones.Seaports
                        if (root.noFlyZones && root.noFlyZones.loading) {
                            return seaports ? qsTr("Checking for seaports nearby…") : qsTr("Checking for airports nearby…")
                        }
                        const distance = root._distanceText(root.noFlyZones ? root.noFlyZones.radius : 0)
                        return seaports ? qsTr("No seaport within %1").arg(distance) : qsTr("No airport within %1").arg(distance)
                    }
                }

                Repeater {
                    model: root.noFlyZones && root.noFlyZones.enabled ? root.noFlyZones.conflicts : []

                    CheckRow {
                        required property var modelData

                        objectName: "planView_airportConflict"
                        ok:         false
                        text:       qsTr("%1 from %2, closer than %3").arg(root._distanceText(modelData.distance))
                                    .arg(root._airportName(modelData)).arg(root._distanceText(root.noFlyZones.radius))
                    }
                }
            }

            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: 1
                color:                  qgcPal.borderSubtle
                visible:                root._showHeader
            }

            PlanPanel {
                id:                     planPanel
                Layout.fillWidth:       true
                Layout.fillHeight:      true
                Layout.leftMargin:      1
                Layout.rightMargin:     1
                editorMap:              root.editorMap
                planMasterController:   root.planMasterController
                onEditingLayerChangeRequested: (layer) => root.editingLayerChangeRequested(layer)
            }

            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: 1
                color:                  qgcPal.borderSubtle
            }

            PlanToolBarIndicators {
                Layout.fillWidth:       true
                Layout.margins:         root._padding * 0.8
                planMasterController:   root.planMasterController
                onToolbarButtonClicked: root.toolbarButtonClicked()
            }
        }
    }

    /// Called when the user picks a mission item on the map
    function showItemInspector() {
        _openPanel()
        planPanel.showItemInspector()
    }

    function showBreachReturnPoint() {
        _openPanel()
        planPanel.showBreachReturnPoint()
    }

    function showFenceInspector() {
        _openPanel()
        planPanel.showFenceInspector()
    }

    /// A line of the plan checks: a green or red dot and what was found
    component CheckRow: RowLayout {
        property bool   ok
        property string text

        Layout.fillWidth:   true
        spacing:            ScreenTools.defaultFontPixelWidth * 0.75

        Rectangle {
            Layout.alignment:       Qt.AlignTop
            Layout.topMargin:       ScreenTools.defaultFontPixelHeight * 0.3
            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 0.5
            Layout.preferredHeight: Layout.preferredWidth
            radius:                 width / 2
            color:                  parent.ok ? qgcPal.colorGreen : qgcPal.colorRed
        }

        QGCLabel {
            Layout.fillWidth:   true
            text:               parent.text
            wrapMode:           Text.WordWrap
            font.pointSize:     ScreenTools.smallFontPointSize
            color:              parent.ok ? qgcPal.textSecondary : qgcPal.textPrimary
        }
    }

    component StatBox: Rectangle {
        property string label
        property string value

        Layout.fillWidth:       true
        Layout.preferredHeight: statColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.1
        radius:                 ScreenTools.defaultFontPixelHeight * 0.75
        color:                  qgcPal.windowCard
        border.color:           qgcPal.borderSubtle

        Column {
            id:                     statColumn
            anchors.left:           parent.left
            anchors.leftMargin:     ScreenTools.defaultFontPixelHeight * 0.75
            anchors.verticalCenter: parent.verticalCenter
            spacing:                ScreenTools.defaultFontPixelHeight * 0.15

            QGCLabel {
                text:           parent.parent.label
                color:          qgcPal.textSecondary
                font.pointSize: ScreenTools.smallFontPointSize * 0.9
            }

            QGCLabel {
                text:           parent.parent.value
                font.family:    ScreenTools.numericFontFamily
                font.weight:    Font.DemiBold
                font.pointSize: ScreenTools.defaultFontPointSize * 1.1
            }
        }
    }
}
