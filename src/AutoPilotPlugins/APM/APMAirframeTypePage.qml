import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.FactControls
import QGroundControl.Controls

/// Chooses the airframe type of a plane, VTOL, copter or boat, and shows the settings that type needs. A change of
/// type writes the parameters APMAirframeTypeController names and reboots the vehicle; a frame not yet set is written
/// at once, as the frame class boxes did.
SetupPage {
    id:             airframeTypePage
    pageComponent:  pageComponent

    Component {
        id: pageComponent

        ColumnLayout {
            id:         mainColumn
            width:      availableWidth
            spacing:    ScreenTools.defaultFontPixelHeight

            APMAirframeTypeController {
                id: controller

                onApplyFailed: (reason) => QGroundControl.showMessageDialog(mainColumn, qsTr("Airframe"), reason)
            }

            QGCPalette { id: qgcPal }

            readonly property real _cardWidth:   ScreenTools.defaultFontPixelWidth * 19
            readonly property real _fieldWidth:  ScreenTools.defaultFontPixelWidth * 16
            readonly property var  _types:       controller.types
            readonly property string _detected:  controller.detectedType
            property string selectedType:        ""

            readonly property var _selected: _typeById(selectedType)
            readonly property var _changes:  selectedType !== "" && selectedType !== _detected && controller.typeAvailable(selectedType)
                                             ? controller.changesForType(selectedType) : []
            readonly property string _familyOrder: {
                const own = _detected !== "" ? _typeById(_detected).family : (_types.find(t => t.available) || { family: "plane" }).family
                return [own].concat(["plane", "vtol", "copter", "boat"].filter(f => f !== own)).join(",")
            }

            // Shared card definitions: [label, parameter] rows, the first parameter the vehicle has of a label is shown
            readonly property var _planeAirspeed: ({ heading: qsTr("Airspeed & throttle"), rows: [
                [qsTr("Cruise airspeed"), "AIRSPEED_CRUISE"], [qsTr("Cruise airspeed"), "TRIM_ARSPD_CM"],
                [qsTr("Minimum airspeed"), "AIRSPEED_MIN"], [qsTr("Minimum airspeed"), "ARSPD_FBW_MIN"],
                [qsTr("Maximum airspeed"), "AIRSPEED_MAX"], [qsTr("Maximum airspeed"), "ARSPD_FBW_MAX"],
                [qsTr("Cruise throttle"), "TRIM_THROTTLE"], [qsTr("Maximum throttle"), "THR_MAX"] ] })
            readonly property var _planeLimits: ({ heading: qsTr("Attitude limits"), rows: [
                [qsTr("Bank angle"), "ROLL_LIMIT_DEG"], [qsTr("Bank angle"), "LIM_ROLL_CD"],
                [qsTr("Climb pitch"), "PTCH_LIM_MAX_DEG"], [qsTr("Climb pitch"), "LIM_PITCH_MAX"],
                [qsTr("Dive pitch"), "PTCH_LIM_MIN_DEG"], [qsTr("Dive pitch"), "LIM_PITCH_MIN"],
                [qsTr("Takeoff: launch detect"), "TKOFF_THR_MINACC"], [qsTr("Landing: flare height"), "LAND_FLARE_ALT"] ] })
            readonly property var _planeFailsafes: ({ heading: qsTr("Failsafes"), rows: [
                [qsTr("Radio failsafe"), "THR_FAILSAFE"], [qsTr("Radio lost, at first"), "FS_SHORT_ACTN"],
                [qsTr("Radio still lost"), "FS_LONG_ACTN"], [qsTr("Still lost after"), "FS_LONG_TIMEOUT"],
                [qsTr("Ground station lost"), "FS_GCS_ENABL"], [qsTr("Battery low"), "BATT_FS_LOW_ACT"] ] })
            readonly property var _vtolFailsafes: ({ heading: qsTr("Failsafes"), rows: [
                [qsTr("Radio lost, at first"), "FS_SHORT_ACTN"], [qsTr("Radio still lost"), "FS_LONG_ACTN"],
                [qsTr("Still lost after"), "FS_LONG_TIMEOUT"], [qsTr("Return ends in"), "Q_RTL_MODE"],
                [qsTr("Battery low"), "BATT_FS_LOW_ACT"] ] })
            readonly property var _outputs: ({ heading: qsTr("Outputs"), rows: [1, 2, 3, 4, 5, 6, 7, 8].map(n => [qsTr("Output %1").arg(n), "SERVO" + n + "_FUNCTION"]) })
            readonly property var _conventionalCheck: ({ heading: qsTr("Control surfaces"), rows: _outputs.rows.slice(0, 4),
                heads: [qsTr("Move"), qsTr("Surface"), qsTr("Should go")],
                check: [[qsTr("Pull stick back"), qsTr("Elevator"), qsTr("Up")], [qsTr("Roll right"), qsTr("Right aileron"), qsTr("Up")],
                        [qsTr("Yaw right"), qsTr("Rudder"), qsTr("Right")]] })
            readonly property var _vTailMixing: ({ heading: qsTr("V-tail mixing"), rows: [
                [qsTr("Mixing gain"), "MIXING_GAIN"], [qsTr("V-tail mixing"), "VTAIL_OUTPUT"],
                [qsTr("Left ruddervator reversed"), "SERVO2_REVERSED"], [qsTr("Right ruddervator reversed"), "SERVO4_REVERSED"] ],
                heads: [qsTr("Move"), qsTr("Left"), qsTr("Right")],
                check: [[qsTr("Pull stick back"), qsTr("Up"), qsTr("Up")], [qsTr("Yaw right"), qsTr("Up"), qsTr("Down")],
                        [qsTr("Yaw left"), qsTr("Down"), qsTr("Up")]] })
            readonly property var _elevonMixing: ({ heading: qsTr("Elevon mixing"), rows: [
                [qsTr("Mixing gain"), "MIXING_GAIN"], [qsTr("Elevon mixing"), "ELEVON_OUTPUT"],
                [qsTr("Left elevon reversed"), "SERVO1_REVERSED"], [qsTr("Right elevon reversed"), "SERVO2_REVERSED"] ],
                heads: [qsTr("Move"), qsTr("Left"), qsTr("Right")],
                check: [[qsTr("Pull stick back"), qsTr("Up"), qsTr("Up")], [qsTr("Roll right"), qsTr("Down"), qsTr("Up")],
                        [qsTr("Roll left"), qsTr("Up"), qsTr("Down")]] })
            readonly property var _vtolMotors: ({ heading: qsTr("VTOL motors & hover"), rows: [
                [qsTr("VTOL enabled"), "Q_ENABLE"], [qsTr("Lift frame"), "Q_FRAME_CLASS"], [qsTr("Motor layout"), "Q_FRAME_TYPE"],
                [qsTr("Hover tilt limit"), "Q_ANGLE_MAX"], [qsTr("Final descent speed"), "Q_LAND_FINAL_SPD"] ] })
            readonly property var _transition: ({ heading: qsTr("Transition"), rows: [
                [qsTr("Forward flight from"), "AIRSPEED_MIN"], [qsTr("Forward flight from"), "ARSPD_FBW_MIN"],
                [qsTr("Transition time"), "Q_TRANSITION_MS"], [qsTr("Motors help below"), "Q_ASSIST_SPEED"],
                [qsTr("Motors help under height"), "Q_ASSIST_ALT"] ] })
            readonly property var _tilt: ({ heading: qsTr("Tilt"), rows: [
                [qsTr("Tilt enabled"), "Q_TILT_ENABLE"], [qsTr("Tilt type"), "Q_TILT_TYPE"], [qsTr("Tilting motors"), "Q_TILT_MASK"],
                [qsTr("Tilt up rate"), "Q_TILT_RATE_UP"], [qsTr("Tilt down rate"), "Q_TILT_RATE_DN"],
                [qsTr("Tilt in forward hover"), "Q_TILT_MAX"], [qsTr("Yaw tilt angle"), "Q_TILT_YAW_ANGLE"] ] })
            readonly property var _tailsitter: ({ heading: qsTr("Tailsitter"), rows: [
                [qsTr("Tailsitter"), "Q_TAILSIT_ENABLE"], [qsTr("Transition angle"), "Q_TAILSIT_ANGLE"],
                [qsTr("Stick input in hover"), "Q_TAILSIT_INPUT"], [qsTr("Motors in forward flight"), "Q_TAILSIT_MOTMX"],
                [qsTr("Surface gain in hover"), "Q_TAILSIT_VHGAIN"] ] })
            readonly property var _tiltFacts: [[qsTr("Tilt type"), "Q_TILT_TYPE"], [qsTr("Tilt rate"), "Q_TILT_RATE_UP"],
                                               [qsTr("Transition"), "AIRSPEED_MIN", "ARSPD_FBW_MIN"], [qsTr("Return ends"), "Q_RTL_MODE"]]
            readonly property var _tailsitterFacts: [[qsTr("Transition angle"), "Q_TAILSIT_ANGLE"], [qsTr("Hover input"), "Q_TAILSIT_INPUT"],
                                                     [qsTr("Transition"), "AIRSPEED_MIN", "ARSPD_FBW_MIN"], [qsTr("Return ends"), "Q_RTL_MODE"]]
            readonly property var _liftFacts: [[qsTr("Transition"), "AIRSPEED_MIN", "ARSPD_FBW_MIN"], [qsTr("Lift frame"), "Q_FRAME_CLASS"],
                                               [qsTr("Assist below"), "Q_ASSIST_SPEED"], [qsTr("Return ends"), "Q_RTL_MODE"]]
            readonly property var _liftCards: [_vtolMotors, _transition, _conventionalCheck, _vtolFailsafes]
            readonly property var _copterLayout: ({ heading: qsTr("Frame"), rows: [[qsTr("Motor layout"), "FRAME_TYPE"]] })
            readonly property var _copterMotors: ({ heading: qsTr("Motors"), rows: [
                [qsTr("Spin when armed"), "MOT_SPIN_ARM"], [qsTr("Minimum in flight"), "MOT_SPIN_MIN"],
                [qsTr("Hover throttle"), "MOT_THST_HOVER"], [qsTr("Learn hover throttle"), "MOT_HOVER_LEARN"],
                [qsTr("ESC protocol"), "MOT_PWM_TYPE"] ] })
            readonly property var _copterLimits: ({ heading: qsTr("Flight limits"), rows: [
                [qsTr("Lean angle"), "ANGLE_MAX"], [qsTr("Climb speed"), "PILOT_SPEED_UP"], [qsTr("Descent speed"), "PILOT_SPEED_DN"],
                [qsTr("Waypoint speed"), "WPNAV_SPEED"], [qsTr("Return altitude"), "RTL_ALT"] ] })
            readonly property var _copterFailsafes: ({ heading: qsTr("Failsafes"), rows: [
                [qsTr("Radio lost"), "FS_THR_ENABLE"], [qsTr("Ground station lost"), "FS_GCS_ENABLE"],
                [qsTr("Battery low"), "BATT_FS_LOW_ACT"], [qsTr("Crash check"), "FS_CRASH_CHECK"], [qsTr("Fence"), "FENCE_ENABLE"] ] })
            readonly property var _heliRotor: ({ heading: qsTr("Rotor & swashplate"), rows: [
                [qsTr("Swashplate"), "H_SW_TYPE"], [qsTr("Swashplate"), "H_SWASH_TYPE"], [qsTr("Rotor speed control"), "H_RSC_MODE"],
                [qsTr("Rotor speed setpoint"), "H_RSC_SETPOINT"], [qsTr("Collective minimum"), "H_COL_MIN"],
                [qsTr("Collective maximum"), "H_COL_MAX"], [qsTr("Tail"), "H_TAIL_TYPE"] ] })

            readonly property var _content: ({
                planeConv: { note: qsTr("Ailerons on the wing, an elevator and rudder on the tail; a T-tail is set up the same way. Check each surface moves the right way before the first flight."),
                             facts: [[qsTr("Cruise"), "AIRSPEED_CRUISE", "TRIM_ARSPD_CM"], [qsTr("Minimum"), "AIRSPEED_MIN", "ARSPD_FBW_MIN"], [qsTr("Bank"), "ROLL_LIMIT_DEG", "LIM_ROLL_CD"], [qsTr("Radio lost"), "FS_LONG_ACTN"]],
                             cards: [_conventionalCheck, _planeAirspeed, _planeLimits, _planeFailsafes] },
                planeV:    { note: qsTr("Two ruddervators do the work of the elevator and rudder together: ArduPilot mixes pitch and yaw onto V-tail Left and V-tail Right. An inverted V-tail is the same with yaw the other way: reverse it if the table's yaw rows come out swapped."),
                             facts: [[qsTr("Cruise"), "AIRSPEED_CRUISE", "TRIM_ARSPD_CM"], [qsTr("Mixing"), "MIXING_GAIN"], [qsTr("Bank"), "ROLL_LIMIT_DEG", "LIM_ROLL_CD"], [qsTr("Radio lost"), "FS_LONG_ACTN"]],
                             cards: [_vTailMixing, _planeAirspeed, _planeLimits, _planeFailsafes] },
                planeDelta: { note: qsTr("No tail: two elevons on the wing's trailing edge do pitch and roll together, mixed by ArduPilot onto Elevon Left and Elevon Right."),
                             facts: [[qsTr("Cruise"), "AIRSPEED_CRUISE", "TRIM_ARSPD_CM"], [qsTr("Mixing"), "MIXING_GAIN"], [qsTr("Bank"), "ROLL_LIMIT_DEG", "LIM_ROLL_CD"], [qsTr("Radio lost"), "FS_LONG_ACTN"]],
                             cards: [_elevonMixing, _planeAirspeed, _planeLimits, _planeFailsafes] },
                planeTwinBoom: { note: qsTr("Two booms carry the tail, with a rudder at the end of each. Both rudder outputs are Rudder, so they move together. For an inverted V on the booms, choose V-tail."),
                             facts: [[qsTr("Cruise"), "AIRSPEED_CRUISE", "TRIM_ARSPD_CM"], [qsTr("Minimum"), "AIRSPEED_MIN", "ARSPD_FBW_MIN"], [qsTr("Bank"), "ROLL_LIMIT_DEG", "LIM_ROLL_CD"], [qsTr("Radio lost"), "FS_LONG_ACTN"]],
                             cards: [_conventionalCheck, _planeAirspeed, _planeLimits, _planeFailsafes] },
                planeTwinMotor: { note: qsTr("Two motors, on Throttle Left and Throttle Right. ArduPilot can also yaw with the difference in their thrust, which helps a plane with a small rudder."),
                             facts: [[qsTr("Cruise"), "AIRSPEED_CRUISE", "TRIM_ARSPD_CM"], [qsTr("Thrust yaw"), "RUDD_DT_GAIN"], [qsTr("Bank"), "ROLL_LIMIT_DEG", "LIM_ROLL_CD"], [qsTr("Radio lost"), "FS_LONG_ACTN"]],
                             cards: [{ heading: qsTr("Twin motors"), rows: [[qsTr("Yaw by thrust difference"), "RUDD_DT_GAIN"], [qsTr("Output 3"), "SERVO3_FUNCTION"], [qsTr("Output 4"), "SERVO4_FUNCTION"]] },
                                     _conventionalCheck, _planeAirspeed, _planeFailsafes] },
                planeGlider: { note: qsTr("No motor: launched by hand, bungee or tow. ArduPilot can find thermals and circle in them to gain height."),
                             facts: [[qsTr("Cruise"), "AIRSPEED_CRUISE", "TRIM_ARSPD_CM"], [qsTr("Soaring"), "SOAR_ENABLE"], [qsTr("Bank"), "ROLL_LIMIT_DEG", "LIM_ROLL_CD"], [qsTr("Radio lost"), "FS_LONG_ACTN"]],
                             cards: [{ heading: qsTr("Soaring"), rows: [[qsTr("Thermal soaring"), "SOAR_ENABLE"], [qsTr("Climb that starts a thermal"), "SOAR_VSPEED"], [qsTr("Highest altitude"), "SOAR_ALT_MAX"], [qsTr("Lowest altitude"), "SOAR_ALT_MIN"]] },
                                     _conventionalCheck, _planeLimits, _planeFailsafes] },
                vtolHexa:  { note: qsTr("Six lift motors (Motor 1–6, ArduCopter hexa order) for hover, a pusher for forward flight and a normal tail."),
                             facts: _liftFacts, cards: _liftCards },
                vtolOcta:  { note: qsTr("Eight lift motors (Motor 1–8, ArduCopter octa order) for hover, a pusher for forward flight and a normal tail."),
                             facts: _liftFacts, cards: _liftCards },
                vtolOctaQuad: { note: qsTr("Four coaxial pairs of lift motors (Motor 1–8, OctaQuad order) for hover, a pusher and a normal tail."),
                             facts: _liftFacts, cards: _liftCards },
                vtolY6:    { note: qsTr("Three coaxial pairs of lift motors (Motor 1–6, Y6 order) for hover, a pusher and a normal tail."),
                             facts: _liftFacts, cards: _liftCards },
                vtolTiltTri: { note: qsTr("The two front motors tilt from hover to forward flight (Tilt Motors Front); the rear motor tilts for yaw (Motor Tilt). The tail surfaces stay as they are wired."),
                             facts: _tiltFacts, cards: [_tilt, _transition, _vtolMotors, _vtolFailsafes] },
                vtolTiltQuad: { note: qsTr("All four motors tilt forward for cruise (Tilt Motors Front and Rear), so there is no separate pusher. The tail surfaces stay as they are wired."),
                             facts: _tiltFacts, cards: [_tilt, _transition, _vtolMotors, _vtolFailsafes] },
                vtolTiltBi: { note: qsTr("Two motors on tilt servos (Tilt Motor Front Left and Right) lift it in hover and pull it in forward flight, usually on a flying wing."),
                             facts: _tiltFacts, cards: [_tilt, _transition, _elevonMixing, _vtolFailsafes] },
                vtolTailsitQuad: { note: qsTr("Stands on its tail and pitches over to fly. Four copter motors (Motor 1–4) control it in hover; the surfaces stay as they are wired."),
                             facts: _tailsitterFacts, cards: [_tailsitter, _transition, _vtolMotors, _vtolFailsafes] },
                vtolTailsitDuo: { note: qsTr("Stands on its tail with two motors (Throttle Left and Right) and elevons, which steer it in hover as well as in forward flight."),
                             facts: _tailsitterFacts, cards: [_tailsitter, _transition, _elevonMixing, _vtolFailsafes] },
                vtolConv:  { note: qsTr("Four lift motors for hover, a pusher for forward flight, and a normal tail. The lift motors are Motor 1–4, in the ArduCopter X order."),
                             facts: [[qsTr("Transition"), "AIRSPEED_MIN", "ARSPD_FBW_MIN"], [qsTr("Time"), "Q_TRANSITION_MS"], [qsTr("Assist below"), "Q_ASSIST_SPEED"], [qsTr("Return ends"), "Q_RTL_MODE"]],
                             cards: [_vtolMotors, _transition, _conventionalCheck, _vtolFailsafes] },
                vtolV:     { note: qsTr("Lift motors with a V-tail. In hover the motors keep it level; in forward flight the ruddervators take over, mixed as on the V-tail plane."),
                             facts: [[qsTr("Transition"), "AIRSPEED_MIN", "ARSPD_FBW_MIN"], [qsTr("Mixing"), "MIXING_GAIN"], [qsTr("Assist below"), "Q_ASSIST_SPEED"], [qsTr("Return ends"), "Q_RTL_MODE"]],
                             cards: [_vtolMotors, _transition, _vTailMixing, _vtolFailsafes] },
                vtolDelta: { note: qsTr("A delta with four lift motors for hover and a pusher for forward flight. Two elevons do pitch and roll. A delta that takes off on its tail is a duo-motor tailsitter."),
                             facts: [[qsTr("Transition"), "AIRSPEED_MIN", "ARSPD_FBW_MIN"], [qsTr("Mixing"), "MIXING_GAIN"], [qsTr("Assist below"), "Q_ASSIST_SPEED"], [qsTr("Return ends"), "Q_RTL_MODE"]],
                             cards: [_vtolMotors, _transition, _elevonMixing, _vtolFailsafes] },
                tri:       { note: qsTr("Three motors, with a servo tilting the tail motor for yaw. Check the tail servo turns the nose the way you yaw before flying."),
                             facts: [[qsTr("Lean"), "ANGLE_MAX"], [qsTr("Hover"), "MOT_THST_HOVER"], [qsTr("Tail travel"), "MOT_YAW_SV_ANGLE"], [qsTr("Radio lost"), "FS_THR_ENABLE"]],
                             cards: [{ heading: qsTr("Tail servo"), rows: [[qsTr("Tail servo travel"), "MOT_YAW_SV_ANGLE"], [qsTr("Tail servo output"), "SERVO7_FUNCTION"], [qsTr("Tail servo reversed"), "SERVO7_REVERSED"]] },
                                     _copterMotors, _copterLimits, _copterFailsafes] },
                heli:      { note: qsTr("A main rotor with a swashplate and a tail rotor. Helicopters run the ArduCopter Heli firmware."),
                             facts: [[qsTr("Rotor speed"), "H_RSC_MODE"], [qsTr("Swashplate"), "H_SW_TYPE", "H_SWASH_TYPE"], [qsTr("Lean"), "ANGLE_MAX"], [qsTr("Radio lost"), "FS_THR_ENABLE"]],
                             cards: [_heliRotor, _copterLimits, _copterFailsafes] },
                heliDual:  { note: qsTr("Two main rotors, in tandem or side by side, each with a swashplate. Runs the ArduCopter Heli firmware."),
                             facts: [[qsTr("Layout"), "H_DUAL_MODE"], [qsTr("Rotor speed"), "H_RSC_MODE"], [qsTr("Lean"), "ANGLE_MAX"], [qsTr("Radio lost"), "FS_THR_ENABLE"]],
                             cards: [{ heading: qsTr("Rotors"), rows: [[qsTr("Layout"), "H_DUAL_MODE"], [qsTr("Front swashplate"), "H_SW_TYPE"], [qsTr("Rear swashplate"), "H_SW2_TYPE"], [qsTr("Rotor speed control"), "H_RSC_MODE"]] },
                                     _copterLimits, _copterFailsafes] },
                heliQuad:  { note: qsTr("Four rotors that change their blade pitch, driven at one speed. Runs the ArduCopter Heli firmware."),
                             facts: [[qsTr("Rotor speed"), "H_RSC_MODE"], [qsTr("Lean"), "ANGLE_MAX"], [qsTr("Return alt"), "RTL_ALT"], [qsTr("Radio lost"), "FS_THR_ENABLE"]],
                             cards: [_heliRotor, _copterLimits, _copterFailsafes] },
                boat:      { note: qsTr("Twin motors steer by their difference and can spin on the spot; a rudder boat steers with its rudder. More on the Boat page."),
                             facts: [[qsTr("Cruise"), "CRUISE_SPEED"], [qsTr("Arrive within"), "WP_RADIUS"], [qsTr("Spin above"), "WP_PIVOT_ANGLE"], [qsTr("Link lost"), "FS_ACTION"]],
                             cards: [{ heading: qsTr("Navigation"), rows: [[qsTr("Cruise speed"), "CRUISE_SPEED"], [qsTr("Cruise throttle"), "CRUISE_THROTTLE"], [qsTr("Arrival radius"), "WP_RADIUS"]] },
                                     { heading: qsTr("Turning & holding"), rows: [[qsTr("Spin on the spot above"), "WP_PIVOT_ANGLE"], [qsTr("Holding position"), "LOIT_TYPE"], [qsTr("Drift allowed"), "LOIT_RADIUS"]] },
                                     { heading: qsTr("Failsafes"), rows: [[qsTr("Radio or GCS lost"), "FS_ACTION"], [qsTr("After"), "FS_TIMEOUT"], [qsTr("Battery low"), "BATT_FS_LOW_ACT"], [qsTr("Stuck"), "FS_CRASH_CHECK"]] }] }
            })
            readonly property var _multirotorContent: ({
                note: qsTr("Fixed motors in the layout of the frame. Motor order and spin direction follow ArduCopter: check them on the Motors page before the first flight."),
                facts: [[qsTr("Lean"), "ANGLE_MAX"], [qsTr("Hover"), "MOT_THST_HOVER"], [qsTr("Layout"), "FRAME_TYPE"], [qsTr("Radio lost"), "FS_THR_ENABLE"]],
                cards: [_copterLayout, _copterMotors, _copterLimits, _copterFailsafes] })

            function _typeById(id) {
                return _types.find(t => t.id === id) || null
            }

            function _contentOf(type) {
                if (!type) {
                    return null
                }
                return _content[type.id] || (type.family === "copter" ? _multirotorContent : null)
            }

            /// The first of @a names the vehicle has, "" for none
            function _firstParam(names) {
                return names.find(name => controller.parameterExists(-1, name)) || ""
            }

            function _factText(name) {
                if (name === "") {
                    return "--"
                }
                const fact = controller.getParameterFact(-1, name)
                return fact.enumStrings.length > 0 ? fact.enumStringValue : (fact.valueString + (fact.units !== "" ? " " + fact.units : ""))
            }

            /// The rows of a card the vehicle has parameters for, each label once
            function _rowsOf(card) {
                let rows = []
                let labels = []
                for (const row of card.rows) {
                    if (!labels.includes(row[0]) && controller.parameterExists(-1, row[1])) {
                        rows.push(row)
                        labels.push(row[0])
                    }
                }
                return rows
            }

            function _select(id) {
                selectedType = id
                // A frame not set yet is written at once, without asking or rebooting
                if (_detected === "" && controller.typeAvailable(id) && controller.changesForType(id).length > 0) {
                    controller.applyType(id, false)
                }
            }

            // After the bindings that follow the detected type, not in the middle of them
            on_DetectedChanged: Qt.callLater(() => {
                if (_detected !== "") {
                    selectedType = _detected
                }
            })

            Component.onCompleted: {
                const first = _types.find(t => t.available)
                selectedType = _detected !== "" ? _detected : (first ? first.id : "")
            }

            QGCLabel {
                Layout.fillWidth:   true
                wrapMode:           Text.WordWrap
                text:               qsTr("Choose what you are setting up. Types that need other firmware are shown dimmed: change firmware on the Firmware page to use them.")
            }

            // Type chooser, the vehicle's own family first
            Repeater {
                model: mainColumn._familyOrder.split(",")

                delegate: ColumnLayout {
                    id: familyColumn

                    required property string modelData
                    readonly property var familyTypes: mainColumn._types.filter(t => t.family === modelData)

                    Layout.fillWidth:   true
                    spacing:            ScreenTools.defaultFontPixelHeight / 2
                    visible:            familyTypes.length > 0

                    QGCLabel {
                        text:           ({ plane: qsTr("Fixed wing"), vtol: qsTr("VTOL"), copter: qsTr("Copter"), boat: qsTr("Boat") })[familyColumn.modelData]
                        font.bold:      true
                        color:          qgcPal.textSecondary
                    }

                    Flow {
                        Layout.fillWidth:   true
                        spacing:            ScreenTools.defaultFontPixelWidth

                        Repeater {
                            model: familyColumn.familyTypes

                            delegate: Rectangle {
                                id: typeCard

                                required property var modelData
                                readonly property bool isSelected: modelData.id === mainColumn.selectedType
                                readonly property bool isDetected: modelData.id === mainColumn._detected

                                objectName:     "apmAirframeBox_" + modelData.key
                                width:          mainColumn._cardWidth
                                height:         cardColumn.implicitHeight + ScreenTools.defaultFontPixelHeight
                                radius:         ScreenTools.defaultFontPixelHeight * 0.75
                                color:          isSelected ? Qt.alpha(qgcPal.accent, 0.16) : qgcPal.windowCard
                                border.color:   isSelected ? qgcPal.accent : qgcPal.borderSubtle
                                border.width:   isSelected ? 2 : 1
                                opacity:        modelData.available ? 1 : 0.45

                                ColumnLayout {
                                    id:                 cardColumn
                                    anchors.left:       parent.left
                                    anchors.right:      parent.right
                                    anchors.top:        parent.top
                                    anchors.margins:    ScreenTools.defaultFontPixelHeight / 2
                                    spacing:            ScreenTools.defaultFontPixelHeight / 4

                                    Image {
                                        Layout.fillWidth:       true
                                        Layout.preferredHeight: width * 0.62
                                        source:                 typeCard.modelData.image
                                        sourceSize.width:       width
                                        fillMode:               Image.PreserveAspectFit
                                        smooth:                 true
                                    }

                                    QGCLabel {
                                        text:           typeCard.modelData.name
                                        font.bold:      true
                                    }

                                    QGCLabel {
                                        Layout.fillWidth:   true
                                        text:               typeCard.isDetected ? qsTr("This vehicle")
                                                            : (typeCard.modelData.available ? typeCard.modelData.subtitle
                                                                                            : qsTr("Needs %1").arg(typeCard.modelData.firmwareName))
                                        color:              typeCard.isDetected ? qgcPal.successText : qgcPal.textSecondary
                                        font.pointSize:     ScreenTools.smallFontPointSize
                                        elide:              Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill:   parent
                                    enabled:        !controller.applying
                                    onClicked:      mainColumn._select(typeCard.modelData.id)
                                }
                            }
                        }
                    }
                }
            }

            // What a change of type writes
            Rectangle {
                objectName:         "apmAirframeTypeChange"
                Layout.fillWidth:   true
                implicitHeight:     changeRow.implicitHeight + ScreenTools.defaultFontPixelHeight
                radius:             ScreenTools.defaultFontPixelHeight / 2
                color:              Qt.alpha(qgcPal.warningText, 0.08)
                border.color:       Qt.alpha(qgcPal.warningText, 0.4)
                visible:            mainColumn._selected !== null && mainColumn.selectedType !== mainColumn._detected
                                    && mainColumn._detected !== ""

                RowLayout {
                    id:                 changeRow
                    anchors.left:       parent.left
                    anchors.right:      parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins:    ScreenTools.defaultFontPixelHeight / 2
                    spacing:            ScreenTools.defaultFontPixelWidth

                    QGCLabel {
                        Layout.fillWidth:   true
                        wrapMode:           Text.WordWrap
                        text: {
                            const type = mainColumn._selected
                            if (!type) {
                                return ""
                            }
                            if (!type.available) {
                                return qsTr("%1 needs the %2 firmware. Load it on the Firmware page, then come back here.")
                                       .arg(type.name).arg(type.firmwareName)
                            }
                            const secondApply = controller.needsSecondApply(type.id)
                                                ? " " + qsTr("Then come back and Apply again: the lift motors and frame are set once VTOL is on.") : ""
                            return qsTr("Change this vehicle to %1 · %2? Applying sets %3, then reboots the vehicle. Settings that only the new type has appear after the reboot.")
                                   .arg(type.name).arg(type.subtitle)
                                   .arg(mainColumn._changes.map(c => c.text).join(", ")) + secondApply
                        }
                    }

                    QGCButton {
                        text:       qsTr("Cancel")
                        visible:    !controller.applying
                        onClicked:  mainColumn.selectedType = mainColumn._detected
                    }

                    QGCButton {
                        objectName: "apmAirframeTypeApply"
                        primary:    true
                        text:       controller.applying ? qsTr("Writing…") : qsTr("Apply & reboot")
                        enabled:    !controller.applying && mainColumn._changes.length > 0
                        visible:    mainColumn._selected !== null && mainColumn._selected.available
                        onClicked: {
                            QGroundControl.showMessageDialog(mainColumn, qsTr("Change Airframe"),
                                                             qsTr("Write the new airframe parameters and reboot the vehicle?"),
                                                             Dialog.Yes | Dialog.No,
                                                             function() { controller.applyType(mainColumn.selectedType) })
                        }
                    }
                }
            }

            // The selected type: its drawing, outputs and key values
            Rectangle {
                Layout.fillWidth:   true
                implicitHeight:     heroRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.5
                radius:             ScreenTools.defaultFontPixelHeight
                color:              qgcPal.windowPanel
                border.color:       qgcPal.borderSubtle
                visible:            mainColumn._selected !== null

                RowLayout {
                    id:                 heroRow
                    anchors.left:       parent.left
                    anchors.right:      parent.right
                    anchors.top:        parent.top
                    anchors.margins:    ScreenTools.defaultFontPixelHeight * 0.75
                    spacing:            ScreenTools.defaultFontPixelWidth * 2

                    Image {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelWidth * 34
                        Layout.preferredHeight: Layout.preferredWidth * 0.77
                        source:                 mainColumn._selected ? mainColumn._selected.image : ""
                        sourceSize.width:       width
                        fillMode:               Image.PreserveAspectFit
                        smooth:                 true
                    }

                    ColumnLayout {
                        Layout.fillWidth:   true
                        spacing:            ScreenTools.defaultFontPixelHeight / 2

                        QGCLabel {
                            text:           mainColumn._selected ? mainColumn._selected.name + " · " + mainColumn._selected.subtitle : ""
                            font.pointSize: ScreenTools.largeFontPointSize
                            font.bold:      true
                        }

                        QGCLabel {
                            Layout.fillWidth:   true
                            wrapMode:           Text.WordWrap
                            color:              qgcPal.textSecondary
                            text: {
                                const content = mainColumn._contentOf(mainColumn._selected)
                                return content ? content.note : ""
                            }
                        }

                        QGCLabel {
                            text:           qsTr("Outputs")
                            font.pointSize: ScreenTools.smallFontPointSize
                            color:          qgcPal.textSecondary
                            visible:        mainColumn.selectedType === mainColumn._detected && controller.outputs.length > 0
                        }

                        Flow {
                            Layout.fillWidth:   true
                            spacing:            ScreenTools.defaultFontPixelWidth / 2
                            visible:            mainColumn.selectedType === mainColumn._detected

                            Repeater {
                                model: controller.outputs

                                delegate: Rectangle {
                                    required property var modelData

                                    width:          outputLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 2
                                    height:         outputLabel.implicitHeight + ScreenTools.defaultFontPixelHeight / 2
                                    radius:         ScreenTools.defaultFontPixelHeight / 3
                                    color:          modelData.motor ? Qt.alpha(qgcPal.accent, 0.18) : qgcPal.windowCard
                                    border.color:   qgcPal.borderSubtle

                                    QGCLabel {
                                        id:                 outputLabel
                                        anchors.centerIn:   parent
                                        text:               parent.modelData.output + "  " + parent.modelData.name
                                        font.pointSize:     ScreenTools.smallFontPointSize
                                    }
                                }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth:   true
                            columns:            4
                            columnSpacing:      ScreenTools.defaultFontPixelWidth
                            visible:            mainColumn.selectedType === mainColumn._detected

                            Repeater {
                                model: {
                                    const content = mainColumn._contentOf(mainColumn._selected)
                                    return content ? content.facts : []
                                }

                                delegate: Rectangle {
                                    required property var modelData

                                    Layout.fillWidth:   true
                                    implicitHeight:     factColumn.implicitHeight + ScreenTools.defaultFontPixelHeight / 2
                                    radius:             ScreenTools.defaultFontPixelHeight / 2
                                    color:              qgcPal.windowCard
                                    border.color:       qgcPal.borderSubtle

                                    ColumnLayout {
                                        id:                 factColumn
                                        anchors.left:       parent.left
                                        anchors.right:      parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.margins:    ScreenTools.defaultFontPixelWidth
                                        spacing:            0

                                        QGCLabel {
                                            text:           parent.parent.modelData[0]
                                            font.pointSize: ScreenTools.smallFontPointSize
                                            color:          qgcPal.textSecondary
                                        }

                                        QGCLabel {
                                            Layout.fillWidth:   true
                                            text:               mainColumn._factText(mainColumn._firstParam(parent.parent.modelData.slice(1)))
                                            font.family:        ScreenTools.numericFontFamily
                                            font.bold:          true
                                            elide:              Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // The settings of the selected type
            GridLayout {
                Layout.fillWidth:   true
                columns:            mainColumn.width > ScreenTools.defaultFontPixelWidth * 150 ? 3 : (mainColumn.width > ScreenTools.defaultFontPixelWidth * 95 ? 2 : 1)
                columnSpacing:      ScreenTools.defaultFontPixelWidth * 2
                rowSpacing:         ScreenTools.defaultFontPixelHeight

                Repeater {
                    model: {
                        const content = mainColumn._contentOf(mainColumn._selected)
                        return content ? content.cards : []
                    }

                    delegate: ConfigSection {
                        id: settingsCard

                        required property var modelData
                        readonly property var rows: mainColumn._rowsOf(modelData)

                        Layout.fillWidth:       true
                        Layout.alignment:       Qt.AlignTop
                        Layout.preferredWidth:  1
                        heading:                modelData.heading
                        visible:                rows.length > 0 || !!modelData.check

                        Repeater {
                            model: settingsCard.rows

                            delegate: Item {
                                id: parameterRow

                                required property var modelData
                                readonly property var parameterFact: controller.getParameterFact(-1, modelData[1])

                                Layout.fillWidth:   true
                                implicitHeight:     fieldLoader.implicitHeight

                                Loader {
                                    id:                 fieldLoader
                                    anchors.left:       parent.left
                                    anchors.right:      parent.right
                                    sourceComponent:    parameterRow.parameterFact.enumStrings.length > 0 ? choiceField : valueField
                                }

                                Component {
                                    id: choiceField

                                    LabelledFactComboBox {
                                        label:                  parameterRow.modelData[0]
                                        fact:                   parameterRow.parameterFact
                                        indexModel:             false
                                        comboBoxPreferredWidth: mainColumn._fieldWidth
                                    }
                                }

                                Component {
                                    id: valueField

                                    LabelledFactTextField {
                                        label:                      parameterRow.modelData[0]
                                        fact:                       parameterRow.parameterFact
                                        textFieldPreferredWidth:    mainColumn._fieldWidth
                                    }
                                }
                            }
                        }

                        // Which way the surfaces should move: the check before the first flight
                        GridLayout {
                            Layout.fillWidth:   true
                            columns:            3
                            columnSpacing:      ScreenTools.defaultFontPixelWidth * 2
                            visible:            !!settingsCard.modelData.check

                            Repeater {
                                model: settingsCard.modelData.check ? [settingsCard.modelData.heads].concat(settingsCard.modelData.check).reduce((all, row) => all.concat(row), []) : []

                                delegate: QGCLabel {
                                    required property string modelData
                                    required property int index

                                    Layout.fillWidth:   index % 3 === 0
                                    text:               modelData
                                    font.pointSize:     index < 3 ? ScreenTools.smallFontPointSize : ScreenTools.defaultFontPointSize
                                    color:              index < 3 ? qgcPal.textSecondary : qgcPal.textPrimary
                                    font.bold:          index >= 3 && index % 3 !== 0
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
