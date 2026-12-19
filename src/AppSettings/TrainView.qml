import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Train: start a simulated aircraft to practise with. The aircraft are picked from cards with their figures; the
/// other simulated vehicle types connect for setup and planning but do not move.
Rectangle {
    id: root

    objectName: "trainView"
    color:      qgcPal.window

    readonly property var   _airframes:         QGroundControl.simulatorAirframes()
    property int            _selected:          0
    readonly property var   _airframe:          _airframes.length > 0 ? _airframes[Math.min(_selected, _airframes.length - 1)] : null
    readonly property var   _speeds:            [1, 2, 5, 10, 20]
    readonly property real  _margins:           ScreenTools.defaultFontPixelHeight * 1.25
    readonly property real  _radius:            ScreenTools.defaultFontPixelHeight * 1.125
    readonly property bool  _wide:              width > ScreenTools.defaultFontPixelHeight * 60
    readonly property var   _homeLocations:     [qsTr("PX4 SITL Default"), qsTr("ArduPilot SITL Default"), qsTr("Terrain Test"),
                                                 qsTr("Laguna de Bay (water)"), qsTr("Manila Bay (water)")]

    function _speedText(metersSecond) {
        return QGroundControl.unitsConversion.metersSecondToAppSettingsSpeedUnits(metersSecond).toFixed(0) + " "
                + QGroundControl.unitsConversion.appSettingsSpeedUnitsString
    }

    function _heightText(meters) {
        return QGroundControl.unitsConversion.metersToAppSettingsVerticalDistanceUnits(meters).toFixed(0) + " "
                + QGroundControl.unitsConversion.appSettingsVerticalDistanceUnitsString
    }

    function _start(entry) {
        QGroundControl.startMockLink({
            name:                   entry.name,
            firmware:               entry.firmware,
            vehicle:                entry.vehicle,
            sendStatus:             false,
            enableCamera:           cameraSwitch.checked,
            enableGimbal:           gimbalSwitch.checked,
            enableProximity:        false,
            enableADSB:             adsbSwitch.checked,
            simulateFlight:         !!entry.airframe,
            simulatedAirframe:      entry.airframe ? entry.airframe.id : "",
            simulationSpeed:        entry.airframe ? _speeds[Math.max(0, speedControl.currentIndex)] : 1,
            apmStartFreshParams:    false,
            videoStreamType:        0,
            homeLocation:           Math.max(0, homeCombo.currentIndex)
        })
        mainWindow.showFlyView()
    }

    QGCPalette { id: qgcPal; colorGroupEnabled: true }

    QGCFlickable {
        anchors.fill:   parent
        contentWidth:   width
        contentHeight:  column.height + root._margins * 2
        clip:           true

        ColumnLayout {
            id:         column
            x:          root._margins
            y:          root._margins
            width:      parent.width - root._margins * 2
            spacing:    root._margins * 0.8

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 0

                    QGCLabel {
                        text:               qsTr("SIMULATOR")
                        color:              qgcPal.accentAlt
                        font.pointSize:     ScreenTools.smallFontPointSize
                        font.weight:        Font.Bold
                        font.letterSpacing: 1.2
                    }

                    QGCLabel {
                        text:           qsTr("Practise without a vehicle")
                        font.pointSize: ScreenTools.defaultFontPointSize * 1.7
                        font.weight:    Font.Bold
                    }
                }

                Item { Layout.fillWidth: true }

                QGCButton {
                    objectName: "train_stopOne"
                    text:       qsTr("Stop one simulated vehicle")
                    onClicked:  QGroundControl.stopOneMockLink()
                }
            }

            GridLayout {
                Layout.fillWidth:   true
                columns:            root._wide ? root._airframes.length + 1 : 1
                columnSpacing:      root._margins * 0.8
                rowSpacing:         root._margins * 0.8

                Repeater {
                    model: root._airframes

                    Rectangle {
                        id: card

                        required property var modelData
                        required property int index

                        readonly property bool _chosen: root._selected === index

                        objectName:             "train_airframe_" + modelData.id
                        Layout.fillWidth:       true
                        Layout.preferredWidth:  1
                        Layout.alignment:       Qt.AlignTop
                        implicitHeight:         cardColumn.implicitHeight
                        radius:                 root._radius
                        color:                  qgcPal.windowPanel
                        border.color:           _chosen ? qgcPal.accent : (cardMouse.containsMouse ? qgcPal.glassBorder : qgcPal.borderSubtle)
                        border.width:           _chosen ? 2 : 1
                        clip:                   true

                        ColumnLayout {
                            id:         cardColumn
                            width:      parent.width
                            spacing:    0

                            Image {
                                Layout.fillWidth:       true
                                Layout.preferredHeight: width * 0.5
                                source:                 card.modelData.id === "mq9" ? "Images/SimMQ9.png" : "Images/SimAlbatross.png"
                                fillMode:               Image.PreserveAspectCrop
                            }

                            ColumnLayout {
                                Layout.fillWidth:   true
                                Layout.margins:     root._margins
                                spacing:            ScreenTools.defaultFontPixelHeight * 0.35

                                RowLayout {
                                    Layout.fillWidth: true

                                    QGCLabel {
                                        Layout.fillWidth:   true
                                        text:               card.modelData.name
                                        font.pointSize:     ScreenTools.defaultFontPointSize * 1.25
                                        font.weight:        Font.Bold
                                    }

                                    Rectangle {
                                        visible:                card._chosen
                                        Layout.preferredWidth:  chosenLabel.implicitWidth + ScreenTools.defaultFontPixelHeight
                                        Layout.preferredHeight: chosenLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.3
                                        radius:                 height / 2
                                        color:                  qgcPal.accent

                                        QGCLabel {
                                            id:                 chosenLabel
                                            anchors.centerIn:   parent
                                            text:               qsTr("Selected")
                                            color:              qgcPal.accentText
                                            font.pointSize:     ScreenTools.smallFontPointSize
                                            font.weight:        Font.DemiBold
                                        }
                                    }
                                }

                                QGCLabel {
                                    Layout.fillWidth:   true
                                    text:               (card.modelData.catapult ? qsTr("Catapult launch") : qsTr("Runway takeoff")) + " · "
                                                        + (card.modelData.fuel ? qsTr("fuel") : qsTr("battery"))
                                    color:              qgcPal.textSecondary
                                    font.pointSize:     ScreenTools.smallFontPointSize
                                }

                                Figure { label: qsTr("Cruise");    value: root._speedText(card.modelData.cruiseSpeed) }
                                Figure { label: qsTr("Top speed"); value: root._speedText(card.modelData.maxSpeed) }
                                Figure { label: qsTr("Ceiling");   value: root._heightText(card.modelData.ceiling) }
                                Figure { label: qsTr("Endurance"); value: qsTr("%1 h").arg(Math.round(card.modelData.enduranceHours)); last: true }
                            }
                        }

                        QGCMouseArea {
                            id:             cardMouse
                            anchors.fill:   parent
                            hoverEnabled:   true
                            onClicked: {
                                root._selected = card.index
                                // The MQ-9 looks through a sensor ball which the gimbal controls turn
                                gimbalSwitch.checked = card.modelData.id === "mq9"
                            }
                        }
                    }
                }

                // How to start
                Rectangle {
                    Layout.fillWidth:       true
                    Layout.preferredWidth:  1
                    Layout.fillHeight:      root._wide
                    implicitHeight:         startColumn.implicitHeight + root._margins * 2
                    radius:                 root._radius
                    color:                  qgcPal.windowPanel
                    border.color:           qgcPal.borderSubtle

                    ColumnLayout {
                        id:                 startColumn
                        anchors.left:       parent.left
                        anchors.right:      parent.right
                        anchors.top:        parent.top
                        anchors.margins:    root._margins
                        spacing:            ScreenTools.defaultFontPixelHeight * 0.7

                        QGCLabel {
                            text:           qsTr("Start at")
                            color:          qgcPal.textSecondary
                            font.pointSize: ScreenTools.smallFontPointSize
                        }

                        QGCComboBox {
                            id:                 homeCombo
                            objectName:         "train_home"
                            Layout.fillWidth:   true
                            model:              root._homeLocations
                            currentIndex:       1
                        }

                        QGCLabel {
                            text:           qsTr("Speed")
                            color:          qgcPal.textSecondary
                            font.pointSize: ScreenTools.smallFontPointSize
                        }

                        QGCSegmentedControl {
                            id:                 speedControl
                            objectNamePrefix:   "train_speed_"
                            model:              root._speeds.map(speed => qsTr("%1×").arg(speed))
                            currentIndex:       0
                            onActivated:        (index) => currentIndex = index
                        }

                        QGCCheckBoxSlider { id: cameraSwitch; Layout.fillWidth: true; text: qsTr("Camera"); checked: true }
                        QGCCheckBoxSlider { id: gimbalSwitch; Layout.fillWidth: true; text: qsTr("Gimbal") }
                        QGCCheckBoxSlider { id: adsbSwitch;   Layout.fillWidth: true; text: qsTr("ADS-B traffic") }

                        QGCButton {
                            objectName:         "train_start"
                            Layout.fillWidth:   true
                            Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.5
                            primary:            true
                            enabled:            !!root._airframe
                            text:               qsTr("Start simulated flight")
                            onClicked: root._start({
                                name:       root._airframe.name,
                                firmware:   MAVLinkEnums.MAV_AUTOPILOT_ARDUPILOTMEGA,
                                vehicle:    MAVLinkEnums.MAV_TYPE_FIXED_WING,
                                airframe:   root._airframe
                            })
                        }
                    }
                }
            }

            // The other simulated vehicle types
            Rectangle {
                Layout.fillWidth:   true
                implicitHeight:     otherFlow.implicitHeight + root._margins * 1.6
                radius:             root._radius
                color:              qgcPal.windowPanel
                border.color:       qgcPal.borderSubtle

                Flow {
                    id:                 otherFlow
                    anchors.left:       parent.left
                    anchors.right:      parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins:    root._margins
                    spacing:            ScreenTools.defaultFontPixelWidth

                    QGCLabel {
                        height:             otherButtons.height
                        verticalAlignment:  Text.AlignVCenter
                        text:               qsTr("OTHER VEHICLES")
                        color:              qgcPal.textSecondary
                        font.pointSize:     ScreenTools.smallFontPointSize
                        font.weight:        Font.Bold
                        font.letterSpacing: 1.2
                        rightPadding:       ScreenTools.defaultFontPixelWidth
                    }

                    Row {
                        id:         otherButtons
                        spacing:    ScreenTools.defaultFontPixelWidth

                        Repeater {
                            model: {
                                const entries = []
                                if (QGroundControl.apmFirmwareSupported) {
                                    entries.push({ name: qsTr("Copter"), linkName: "ArduCopter MockLink", firmware: MAVLinkEnums.MAV_AUTOPILOT_ARDUPILOTMEGA, vehicle: MAVLinkEnums.MAV_TYPE_QUADROTOR })
                                    entries.push({ name: qsTr("Rover"), linkName: "ArduRover MockLink", firmware: MAVLinkEnums.MAV_AUTOPILOT_ARDUPILOTMEGA, vehicle: MAVLinkEnums.MAV_TYPE_GROUND_ROVER })
                                    entries.push({ name: qsTr("Boat"), linkName: "ArduRover Boat MockLink", firmware: MAVLinkEnums.MAV_AUTOPILOT_ARDUPILOTMEGA, vehicle: MAVLinkEnums.MAV_TYPE_SURFACE_BOAT })
                                    entries.push({ name: qsTr("Sub"), linkName: "ArduSub MockLink", firmware: MAVLinkEnums.MAV_AUTOPILOT_ARDUPILOTMEGA, vehicle: MAVLinkEnums.MAV_TYPE_SUBMARINE })
                                }
                                if (QGroundControl.px4ProFirmwareSupported) {
                                    entries.push({ name: qsTr("PX4 copter"), linkName: "PX4 MultiRotor MockLink", firmware: MAVLinkEnums.MAV_AUTOPILOT_PX4, vehicle: MAVLinkEnums.MAV_TYPE_QUADROTOR })
                                }
                                return entries
                            }

                            QGCButton {
                                required property var modelData

                                text:       modelData.name
                                small:      true
                                onClicked:  root._start({ name: modelData.linkName, firmware: modelData.firmware, vehicle: modelData.vehicle })
                            }
                        }
                    }

                    QGCLabel {
                        height:             otherButtons.height
                        verticalAlignment:  Text.AlignVCenter
                        text:               qsTr("These connect for setup and planning, but do not move.")
                        color:              qgcPal.textSecondary
                        font.pointSize:     ScreenTools.smallFontPointSize
                        leftPadding:        ScreenTools.defaultFontPixelWidth
                    }
                }
            }
        }
    }

    /// One figure of an aircraft: its name on the left, the value on the right, over a divider
    component Figure: ColumnLayout {
        property string label
        property string value
        property bool   last: false

        Layout.fillWidth:   true
        spacing:            ScreenTools.defaultFontPixelHeight * 0.3

        RowLayout {
            Layout.fillWidth: true

            QGCLabel { text: parent.parent.label; color: qgcPal.textSecondary }
            Item { Layout.fillWidth: true }
            QGCLabel {
                text:           parent.parent.value
                font.family:    ScreenTools.numericFontFamily
                font.weight:    Font.DemiBold
            }
        }

        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: 1
            color:                  qgcPal.borderSubtle
            visible:                !parent.last
        }
    }
}
