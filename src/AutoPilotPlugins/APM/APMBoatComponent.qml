import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.FactControls
import QGroundControl.Controls

SetupPage {
    id:             boatPage
    pageComponent:  boatPageComponent

    Component {
        id: boatPageComponent

        ColumnLayout {
            id:         boatColumn
            width:      availableWidth
            spacing:    ScreenTools.defaultFontPixelHeight

            FactPanelController { id: controller }

            readonly property real _fieldWidth: ScreenTools.defaultFontPixelWidth * 18

            // ArduPilot output functions that drive a boat
            readonly property int _functionSteering:        26
            readonly property int _functionThrottle:        70
            readonly property int _functionThrottleLeft:    73
            readonly property int _functionThrottleRight:   74

            // How the boat is driven follows from the functions given to its outputs
            readonly property string _steering: {
                let functions = []
                for (let output = 1; output <= 16; output++) {
                    const name = "SERVO" + output + "_FUNCTION"
                    if (controller.parameterExists(-1, name)) {
                        functions.push(controller.getParameterFact(-1, name).rawValue)
                    }
                }
                if (functions.includes(_functionThrottleLeft) && functions.includes(_functionThrottleRight)) {
                    return qsTr("Two motors, steered by their difference (skid steering)")
                }
                if (functions.includes(_functionSteering) && functions.includes(_functionThrottle)) {
                    const vectored = controller.parameterExists(-1, "MOT_VEC_ANGLEMAX")
                                     && controller.getParameterFact(-1, "MOT_VEC_ANGLEMAX").rawValue > 0
                    return vectored ? qsTr("Motor turned by the steering servo (vectored thrust)")
                                    : qsTr("Motor and rudder")
                }
                if (functions.includes(_functionSteering)) {
                    return qsTr("Rudder only: no output drives the motor")
                }
                return qsTr("No output drives the motor or the rudder: set them on the Servo Output page")
            }

            ConfigSection {
                Layout.fillWidth:   true
                heading:            qsTr("Hull and steering")

                LabelledLabel {
                    Layout.fillWidth:   true
                    label:              qsTr("Frame")
                    labelText:          controller.parameterExists(-1, "FRAME_CLASS")
                                        ? controller.getParameterFact(-1, "FRAME_CLASS").enumStringValue : ""
                }

                LabelledLabel {
                    Layout.fillWidth:   true
                    label:              qsTr("Steering")
                    labelText:          boatColumn._steering
                }
            }

            ParameterSection {
                heading:    qsTr("Navigation")
                parameters: [ "CRUISE_SPEED", "CRUISE_THROTTLE", "WP_SPEED", "WP_RADIUS" ]
            }

            ParameterSection {
                heading:    qsTr("Pivot turns")
                parameters: [ "WP_PIVOT_ANGLE", "WP_PIVOT_RATE" ]
            }

            ParameterSection {
                heading:    qsTr("Holding position")
                parameters: [ "LOIT_TYPE", "LOIT_RADIUS" ]
            }

            ParameterSection {
                heading:    qsTr("Failsafes")
                parameters: [ "FS_ACTION", "FS_TIMEOUT", "FS_THR_ENABLE", "FS_GCS_ENABLE", "FS_CRASH_CHECK",
                              "BATT_FS_LOW_ACT", "FENCE_ENABLE", "FENCE_ACTION" ]
            }

            /// The parameters the vehicle has of a list, each with a choice or a value field
            component ParameterSection: ConfigSection {
                id: section

                property var parameters: []

                Layout.fillWidth: true

                Repeater {
                    model: section.parameters.filter(name => controller.parameterExists(-1, name))

                    delegate: Item {
                        id: parameterRow

                        required property string modelData
                        readonly property var parameterFact: controller.getParameterFact(-1, modelData)
                        readonly property bool hasChoices: parameterFact.enumStrings.length > 0

                        Layout.fillWidth:   true
                        implicitHeight:     fieldLoader.implicitHeight

                        Loader {
                            id:                 fieldLoader
                            anchors.left:       parent.left
                            anchors.right:      parent.right
                            sourceComponent:    parameterRow.hasChoices ? choiceField : valueField
                        }

                        Component {
                            id: choiceField

                            LabelledFactComboBox {
                                label:                  parameterRow.parameterFact.shortDescription
                                fact:                   parameterRow.parameterFact
                                indexModel:             false
                                comboBoxPreferredWidth: boatColumn._fieldWidth
                            }
                        }

                        Component {
                            id: valueField

                            LabelledFactTextField {
                                fact:                       parameterRow.parameterFact
                                textFieldPreferredWidth:    boatColumn._fieldWidth
                            }
                        }
                    }
                }
            }
        }
    }
}
