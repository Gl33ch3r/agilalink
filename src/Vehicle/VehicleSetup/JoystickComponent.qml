import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.VehicleSetup
import QGroundControl.FactControls

/// A joystick, gamepad or RC transmitter in USB joystick mode flying the vehicle over MAVLink: the controller and
/// whether it flies the vehicle, the live sticks with their calibration, then the axes, buttons, settings and raw input.
SetupPage {
    id: setupPage

    pageComponent: joystickManager.activeJoystick ? pageComponent : noJoysticksComponent

    Component {
        id: pageComponent

        ColumnLayout {
            id: root
            width:      setupPage.availableWidth
            spacing:    ScreenTools.defaultFontPixelHeight * 0.75

            property Fact   activeJoystickNameFact:     QGroundControl.settingsManager.joystickManagerSettings.activeJoystickName
            property string activeJoystickName:         activeJoystickNameFact.value
            property var    activeVehicle:              QGroundControl.multiVehicleManager.activeVehicle
            property var    activeJoystick:             joystickManager.activeJoystick
            property bool   activeJoystickCalibrated:   activeJoystick ? activeJoystick.settings.calibrated.rawValue : false
            property bool   enabledForVehicle:          joystickManager.activeJoystickEnabledForActiveVehicle
            readonly property bool _armed:              !!activeVehicle && activeVehicle.armed
            readonly property bool _twoColumns:         width > ScreenTools.defaultFontPixelHeight * 60

            QGCPalette { id: qgcPal }

            // ---- The controller and whether it flies the vehicle ----
            Card {
                Layout.fillWidth: true

                RowLayout {
                    Layout.fillWidth:   true
                    spacing:            ScreenTools.defaultFontPixelHeight

                    // Controller badge
                    Rectangle {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 3.4
                        Layout.preferredHeight: Layout.preferredWidth
                        Layout.alignment:       Qt.AlignTop
                        radius:                 ScreenTools.defaultFontPixelHeight * 0.85
                        gradient:               AccentGradient { }

                        QGCColoredImage {
                            anchors.centerIn:   parent
                            width:              parent.width * 0.55
                            height:             width
                            sourceSize.height:  height
                            source:             "/qmlimages/Joystick.png"
                            color:              qgcPal.accentText
                            fillMode:           Image.PreserveAspectFit
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth:   true
                        spacing:            ScreenTools.defaultFontPixelHeight * 0.35

                        QGCLabel {
                            text:           qsTr("Controller")
                            color:          qgcPal.textSecondary
                            font.pointSize: ScreenTools.smallFontPointSize
                        }

                        QGCComboBox {
                            id:                 joystickCombo
                            Layout.fillWidth:   true
                            Layout.maximumWidth: ScreenTools.defaultFontPixelHeight * 24
                            visible:            root.activeJoystickName !== "" && QGroundControl.corePlugin.options.allowJoystickSelection

                            onActivated: (index) => { root.activeJoystickNameFact.rawValue = textAt(index) }

                            function _recalc() {
                                const names = [...(joystickManager.availableJoystickNames || [])]
                                if (root.activeJoystickName && !names.includes(root.activeJoystickName)) {
                                    names.push(root.activeJoystickName)
                                }
                                model = names
                                const index = find(root.activeJoystickName)
                                if (index >= 0) {
                                    currentIndex = index
                                }
                            }

                            Component.onCompleted: _recalc()
                            Connections { target: root; function onActiveJoystickNameChanged() { joystickCombo._recalc() } }
                            Connections { target: joystickManager; function onAvailableJoystickNamesChanged() { joystickCombo._recalc() } }
                        }

                        QGCLabel {
                            visible:        !joystickCombo.visible
                            text:           root.activeJoystick ? root.activeJoystick.name : ""
                            font.weight:    Font.DemiBold
                            font.pointSize: ScreenTools.defaultFontPointSize * 1.2
                        }

                        Flow {
                            Layout.fillWidth:   true
                            spacing:            ScreenTools.defaultFontPixelWidth

                            StatusChip {
                                text:   root.activeJoystickCalibrated ? qsTr("Calibrated") : qsTr("Needs calibration")
                                tone:   root.activeJoystickCalibrated ? "ok" : "warn"
                            }
                            StatusChip {
                                text:       qsTr("Raw joystick mode")
                                tone:       "info"
                                visible:    !!root.activeJoystick && root.activeJoystick.rawJoystickMode
                            }
                            StatusChip {
                                text:       root.enabledForVehicle ? qsTr("Flying the vehicle") : qsTr("Not flying the vehicle")
                                tone:       root.enabledForVehicle ? "accent" : "muted"
                            }
                        }
                    }

                    // The switch that hands the sticks to the vehicle
                    ColumnLayout {
                        Layout.alignment:   Qt.AlignTop
                        spacing:            ScreenTools.defaultFontPixelHeight * 0.25

                        QGCCheckBoxSlider {
                            objectName: "joystick_enableSwitch"
                            text:       qsTr("Fly with this controller")
                            checked:    root.enabledForVehicle
                            enabled:    root.activeJoystickCalibrated
                            onClicked:  joystickManager.activeJoystickEnabledForActiveVehicle = checked
                        }

                        QGCLabel {
                            Layout.maximumWidth:    ScreenTools.defaultFontPixelHeight * 16
                            wrapMode:               Text.WordWrap
                            horizontalAlignment:    Text.AlignRight
                            font.pointSize:         ScreenTools.smallFontPointSize
                            color:                  qgcPal.textSecondary
                            text: !root.activeJoystickCalibrated ? qsTr("Calibrate the sticks first.")
                                  : (root.enabledForVehicle ? qsTr("The sticks are sent to the vehicle over MAVLink.")
                                                           : qsTr("The vehicle ignores this controller."))
                        }
                    }
                }
            }

            // Setup changes the controller's meaning: not while the motors can spin
            Card {
                Layout.fillWidth:   true
                visible:            root._armed
                tint:               qgcPal.warningText

                QGCLabel {
                    Layout.fillWidth:   true
                    wrapMode:           Text.WordWrap
                    text:               qsTr("Disarm the vehicle to calibrate the controller or change its buttons and settings.")
                }
            }

            Loader {
                Layout.fillWidth:   true
                sourceComponent:    root.activeJoystick && !root._armed ? setupComponent : null
            }

            Component {
                id: setupComponent

                GridLayout {
                    id:             setupGrid
                    columns:        root._twoColumns ? 2 : 1
                    columnSpacing:  ScreenTools.defaultFontPixelHeight * 0.75
                    rowSpacing:     ScreenTools.defaultFontPixelHeight * 0.75

                    property var controller: JoystickConfigController {
                        joystick:       joystickManager.activeJoystick
                        statusText:     calibrationStatusLabel
                        cancelButton:   calibrationCancelButton
                        nextButton:     calibrationNextButton
                        joystickMode:   true
                    }
                    readonly property var  _joystick:     controller.joystick
                    readonly property bool _useDeadband:  !!_joystick && _joystick.settings.useDeadband.rawValue

                    Component.onCompleted: controller.start()

                    Connections {
                        target: setupGrid.controller

                        function onCalibrationCompleted() {
                            if (joystickManager.activeJoystickEnabledForActiveVehicle) {
                                return
                            }
                            QGroundControl.showMessageDialog(
                                        root,
                                        qsTr("Fly with this controller"),
                                        qsTr("%1 calibration is complete. Fly the vehicle with it now?").arg(setupGrid._joystick.name),
                                        Dialog.Yes | Dialog.No,
                                        function() { joystickManager.activeJoystickEnabledForActiveVehicle = true })
                        }

                        function onHalfRangeStickSuspected(stickFunctionName, channel) {
                            const joystick = setupGrid._joystick
                            if (!joystick || !joystick.gamepadMappingAvailable || joystick.rawJoystickMode) {
                                return
                            }
                            QGroundControl.showMessageDialog(
                                        root,
                                        qsTr("Joystick Misdetected as Gamepad?"),
                                        qsTr("The %1 input only moves through the top half of its range. This usually means an RC transmitter was misdetected as a gamepad.\n\nSwitch to raw joystick mode and calibrate again?").arg(stickFunctionName),
                                        Dialog.Yes | Dialog.No,
                                        function() { joystick.setRawJoystickMode(true) })
                        }
                    }

                    // ---- Sticks and calibration ----
                    Card {
                        Layout.fillWidth:   true
                        Layout.alignment:   Qt.AlignTop
                        title:              qsTr("Sticks")
                        detail:             setupGrid.controller.calibrating ? qsTr("calibrating…") : ""

                        RowLayout {
                            Layout.fillWidth:   true
                            spacing:            ScreenTools.defaultFontPixelWidth * 2

                            QGCComboBox {
                                model:      [ qsTr("Mode 1"), qsTr("Mode 2"), qsTr("Mode 3"), qsTr("Mode 4") ]
                                enabled:    !setupGrid.controller.calibrating
                                onActivated: (index) => setupGrid.controller.transmitterMode = index + 1
                                Component.onCompleted: currentIndex = setupGrid.controller.transmitterMode - 1
                            }

                            QGCCheckBoxSlider {
                                text:       qsTr("Centred throttle")
                                checked:    setupGrid.controller.centeredThrottle
                                enabled:    !setupGrid.controller.calibrating
                                onClicked:  setupGrid.controller.centeredThrottle = checked
                            }
                        }

                        RowLayout {
                            Layout.alignment:   Qt.AlignHCenter
                            Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.5
                            spacing:            ScreenTools.defaultFontPixelHeight * 2

                            StickPad {
                                positionX:  setupGrid.controller.stickDisplayPositions[0]
                                positionY:  setupGrid.controller.stickDisplayPositions[1]
                                active:     setupGrid.controller.calibrating
                            }
                            StickPad {
                                visible:    !setupGrid.controller.singleStickDisplay
                                positionX:  setupGrid.controller.stickDisplayPositions[2]
                                positionY:  setupGrid.controller.stickDisplayPositions[3]
                                active:     setupGrid.controller.calibrating
                            }
                        }

                        // Calibration steps
                        Rectangle {
                            Layout.fillWidth:       true
                            Layout.topMargin:       ScreenTools.defaultFontPixelHeight * 0.5
                            Layout.preferredHeight: calibrationRow.implicitHeight + ScreenTools.defaultFontPixelHeight
                            radius:                 ScreenTools.defaultFontPixelHeight * 0.6
                            color:                  setupGrid.controller.calibrating ? Qt.alpha(qgcPal.accent, 0.12) : qgcPal.windowCard
                            border.color:           setupGrid.controller.calibrating ? Qt.alpha(qgcPal.accent, 0.45) : qgcPal.borderSubtle

                            RowLayout {
                                id:                     calibrationRow
                                anchors.left:           parent.left
                                anchors.right:          parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.margins:        ScreenTools.defaultFontPixelHeight * 0.5
                                spacing:                ScreenTools.defaultFontPixelWidth

                                QGCLabel {
                                    id:                 calibrationStatusLabel
                                    Layout.fillWidth:   true
                                    wrapMode:           Text.WordWrap
                                    font.pointSize:     ScreenTools.smallFontPointSize * 1.05
                                    color:              text === "" ? qgcPal.textSecondary : qgcPal.textPrimary
                                }

                                QGCButton {
                                    id:         calibrationCancelButton
                                    text:       qsTr("Cancel")
                                    onClicked:  setupGrid.controller.cancelButtonClicked()
                                }

                                QGCButton {
                                    text:       qsTr("One-Sided")
                                    visible:    setupGrid.controller.oneSidedButtonVisible
                                    onClicked:  setupGrid.controller.oneSidedButtonClicked()
                                }

                                QGCButton {
                                    id:         calibrationNextButton
                                    objectName: "joystick_calibrateButton"
                                    primary:    true
                                    text:       qsTr("Calibrate")

                                    onClicked: {
                                        if (text === qsTr("Calibrate") && setupGrid.controller.channelCount < setupGrid.controller.minChannelCount) {
                                            QGroundControl.showMessageDialog(root, qsTr("Joystick Not Ready"),
                                                qsTr("%1 axes or more are needed to fly. Joystick is reporting %2 axes.")
                                                    .arg(setupGrid.controller.minChannelCount).arg(setupGrid.controller.channelCount))
                                            return
                                        }
                                        setupGrid.controller.nextButtonClicked()
                                    }
                                }
                            }
                        }
                    }

                    // ---- What each control is mapped to ----
                    Card {
                        Layout.fillWidth:   true
                        Layout.alignment:   Qt.AlignTop
                        title:              qsTr("Axes")

                        Repeater {
                            model: [
                                { name: qsTr("Pitch"),       enabled: true, mapped: setupGrid.controller.pitchChannelMapped,    value: setupGrid.controller.adjustedPitchChannelValue,    deadband: setupGrid.controller.pitchDeadband },
                                { name: qsTr("Roll"),        enabled: true, mapped: setupGrid.controller.rollChannelMapped,     value: setupGrid.controller.adjustedRollChannelValue,     deadband: setupGrid.controller.rollDeadband },
                                { name: qsTr("Yaw"),         enabled: true, mapped: setupGrid.controller.yawChannelMapped,      value: setupGrid.controller.adjustedYawChannelValue,      deadband: setupGrid.controller.yawDeadband },
                                { name: qsTr("Throttle"),    enabled: true, mapped: setupGrid.controller.throttleChannelMapped, value: setupGrid.controller.adjustedThrottleChannelValue, deadband: setupGrid.controller.throttleDeadband },
                                { name: qsTr("Pitch extension"), enabled: setupGrid.controller.pitchExtensionEnabled, mapped: setupGrid.controller.pitchExtensionChannelMapped, value: setupGrid.controller.adjustedPitchExtensionChannelValue, deadband: setupGrid.controller.pitchExtensionDeadband },
                                { name: qsTr("Roll extension"),  enabled: setupGrid.controller.rollExtensionEnabled,  mapped: setupGrid.controller.rollExtensionChannelMapped,  value: setupGrid.controller.adjustedRollExtensionChannelValue,  deadband: setupGrid.controller.rollExtensionDeadband },
                                { name: qsTr("Aux 1"), enabled: setupGrid.controller.additionalAxis1Enabled, mapped: setupGrid.controller.additionalAxis1ChannelMapped, value: setupGrid.controller.adjustedAdditionalAxis1ChannelValue, deadband: setupGrid.controller.additionalAxis1Deadband },
                                { name: qsTr("Aux 2"), enabled: setupGrid.controller.additionalAxis2Enabled, mapped: setupGrid.controller.additionalAxis2ChannelMapped, value: setupGrid.controller.adjustedAdditionalAxis2ChannelValue, deadband: setupGrid.controller.additionalAxis2Deadband },
                                { name: qsTr("Aux 3"), enabled: setupGrid.controller.additionalAxis3Enabled, mapped: setupGrid.controller.additionalAxis3ChannelMapped, value: setupGrid.controller.adjustedAdditionalAxis3ChannelValue, deadband: setupGrid.controller.additionalAxis3Deadband },
                                { name: qsTr("Aux 4"), enabled: setupGrid.controller.additionalAxis4Enabled, mapped: setupGrid.controller.additionalAxis4ChannelMapped, value: setupGrid.controller.adjustedAdditionalAxis4ChannelValue, deadband: setupGrid.controller.additionalAxis4Deadband },
                                { name: qsTr("Aux 5"), enabled: setupGrid.controller.additionalAxis5Enabled, mapped: setupGrid.controller.additionalAxis5ChannelMapped, value: setupGrid.controller.adjustedAdditionalAxis5ChannelValue, deadband: setupGrid.controller.additionalAxis5Deadband },
                                { name: qsTr("Aux 6"), enabled: setupGrid.controller.additionalAxis6Enabled, mapped: setupGrid.controller.additionalAxis6ChannelMapped, value: setupGrid.controller.adjustedAdditionalAxis6ChannelValue, deadband: setupGrid.controller.additionalAxis6Deadband }
                            ]

                            RowLayout {
                                required property var modelData

                                Layout.fillWidth:   true
                                visible:            modelData.enabled
                                spacing:            ScreenTools.defaultFontPixelWidth

                                QGCLabel {
                                    Layout.preferredWidth:  ScreenTools.defaultFontPixelWidth * 16
                                    text:                   modelData.name
                                    color:                  modelData.mapped ? qgcPal.textPrimary : qgcPal.textSecondary
                                }

                                RemoteControlChannelValueDisplay {
                                    Layout.fillWidth:   true
                                    mode:               RemoteControlChannelValueDisplay.MappedValue
                                    channelValueMin:    setupGrid.controller.channelValueMin
                                    channelValueMax:    setupGrid.controller.channelValueMax
                                    channelMapped:      modelData.mapped
                                    channelValue:       modelData.value
                                    deadbandValue:      modelData.deadband
                                    deadbandEnabled:    setupGrid._useDeadband
                                }
                            }
                        }
                    }

                    // ---- Buttons ----
                    Card {
                        Layout.fillWidth:   true
                        Layout.alignment:   Qt.AlignTop
                        title:              qsTr("Buttons")
                        detail:             qsTr("what each button does")
                        enabled:            !setupGrid.controller.calibrating

                        JoystickComponentButtons {
                            Layout.fillWidth:   true
                            joystick:           setupGrid._joystick
                            controller:         setupGrid.controller
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth:   true
                        Layout.alignment:   Qt.AlignTop
                        spacing:            ScreenTools.defaultFontPixelHeight * 0.75

                        // ---- Settings ----
                        Card {
                            Layout.fillWidth:   true
                            title:              qsTr("Settings")
                            enabled:            !setupGrid.controller.calibrating

                            JoystickComponentSettings {
                                Layout.fillWidth:   true
                                joystick:           setupGrid._joystick
                            }
                        }

                        // ---- Raw input ----
                        Card {
                            Layout.fillWidth:   true
                            title:              qsTr("Live input")
                            detail:             qsTr("%1 axes").arg(setupGrid.controller.channelCount)

                            RemoteControlChannelMonitor {
                                id:                 channelMonitor
                                Layout.fillWidth:   true
                                twoColumn:          false
                                channelCount:       setupGrid.controller.channelCount
                                channelValueMin:    setupGrid.controller.channelValueMin
                                channelValueMax:    setupGrid.controller.channelValueMax

                                Connections {
                                    target: setupGrid.controller
                                    function onRawChannelValueChanged(channel, channelValue) {
                                        channelMonitor.rawChannelValueChanged(channel, channelValue)
                                    }
                                }
                            }

                            JoystickComponentButtonMonitor {
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: noJoysticksComponent

        ColumnLayout {
            width:      setupPage.availableWidth
            spacing:    ScreenTools.defaultFontPixelHeight * 0.75

            QGCPalette { id: qgcPal }

            Card {
                Layout.fillWidth:   true
                title:              qsTr("No controller found")

                QGCLabel {
                    Layout.fillWidth:   true
                    wrapMode:           Text.WordWrap
                    text:               qsTr("Connect a joystick, a gamepad, or an RC transmitter set to USB joystick mode. On EdgeTX and OpenTX radios, plug in the USB cable and choose \"USB Joystick (HID)\". It shows up here as soon as it is connected.")
                }
            }
        }
    }

    /// A rounded panel with an optional title row
    component Card: Rectangle {
        id: card

        property string title
        property string detail
        property color  tint: "transparent"

        default property alias cardContent: cardColumn.data

        implicitHeight: cardColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 2
        radius:         ScreenTools.defaultFontPixelHeight * 1.1
        color:          tint.a > 0 ? Qt.alpha(tint, 0.1) : cardPal.windowPanel
        border.color:   tint.a > 0 ? Qt.alpha(tint, 0.4) : cardPal.borderSubtle

        QGCPalette { id: cardPal; colorGroupEnabled: card.enabled }

        ColumnLayout {
            id:                 cardColumn
            anchors.left:       parent.left
            anchors.right:      parent.right
            anchors.top:        parent.top
            anchors.margins:    ScreenTools.defaultFontPixelHeight
            spacing:            ScreenTools.defaultFontPixelHeight * 0.5

            RowLayout {
                Layout.fillWidth:   true
                visible:            card.title !== ""

                QGCLabel {
                    text:           card.title
                    font.weight:    Font.DemiBold
                }

                Item { Layout.fillWidth: true }

                QGCLabel {
                    text:           card.detail
                    color:          cardPal.textSecondary
                    font.pointSize: ScreenTools.smallFontPointSize
                }
            }
        }
    }

    /// A small rounded status label
    component StatusChip: Rectangle {
        property string text
        property string tone: "muted"   ///< ok, warn, info, accent or muted

        readonly property color _color: tone === "ok" ? chipPal.colorGreen : tone === "warn" ? chipPal.colorOrange
                                        : tone === "info" ? chipPal.colorBlue : tone === "accent" ? chipPal.accent : chipPal.textSecondary

        implicitWidth:  chipLabel.implicitWidth + ScreenTools.defaultFontPixelHeight
        implicitHeight: chipLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.35
        radius:         height / 2
        color:          Qt.alpha(_color, 0.14)
        border.color:   Qt.alpha(_color, 0.45)

        QGCPalette { id: chipPal }

        QGCLabel {
            id:                 chipLabel
            anchors.centerIn:   parent
            text:               parent.text
            color:              parent._color
            font.pointSize:     ScreenTools.smallFontPointSize
            font.weight:        Font.DemiBold
        }
    }

    /// One stick: a pad with cross hairs and the stick's position as a dot
    component StickPad: Rectangle {
        id: pad

        property real positionX: 0      ///< -1 to 1
        property real positionY: 0      ///< -1 to 1, up positive
        property bool active: false

        readonly property real _travel: width / 2 - dot.width * 0.75

        implicitWidth:  ScreenTools.defaultFontPixelHeight * 8
        implicitHeight: implicitWidth
        radius:         width * 0.22
        color:          padPal.windowCard
        border.color:   active ? padPal.accent : padPal.borderSubtle
        border.width:   active ? 2 : 1

        QGCPalette { id: padPal }

        Rectangle { anchors.centerIn: parent; width: parent.width - parent.radius; height: 1; color: padPal.borderSubtle }
        Rectangle { anchors.centerIn: parent; height: parent.height - parent.radius; width: 1; color: padPal.borderSubtle }
        Rectangle {
            anchors.centerIn:   parent
            width:              parent.width * 0.5
            height:             width
            radius:             width / 2
            color:              "transparent"
            border.color:       padPal.borderSubtle
        }

        Rectangle {
            id:     dot
            x:      pad.width / 2 + pad._travel * pad.positionX - width / 2
            y:      pad.height / 2 - pad._travel * pad.positionY - height / 2
            width:  ScreenTools.defaultFontPixelHeight * 1.2
            height: width
            radius: width / 2
            gradient: AccentGradient { }
            border.color:   Qt.alpha("white", 0.6)
        }
    }
}
