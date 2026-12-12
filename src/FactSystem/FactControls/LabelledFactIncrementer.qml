import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Generic increment/decrement control for a numeric Fact.
/// Shows a label, a "-" button, the current value with its units,
/// and a "+" button.  Clamped to fact.min / fact.max.
///
/// Properties:
///   fact    - The Fact to control (required).
///   label   - Display label (defaults to fact.label).
///   step    - Amount added/subtracted per click (default 5).
RowLayout {
    id:      root

    property string label:      fact.label
    property Fact   fact
    property real   step:       5

    spacing: ScreenTools.defaultFontPixelWidth * 2

    QGCPalette { id: qgcPal; colorGroupEnabled: root.enabled }

    QGCLabel {
        Layout.fillWidth:    true
        Layout.minimumWidth: implicitWidth
        text:                root.label
        font.weight:         Font.Medium
    }

    // One rounded track holding both buttons and the value
    Rectangle {
        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2.1
        Layout.preferredWidth:  stepperRow.implicitWidth
        radius:                 ScreenTools.defaultFontPixelHeight * 0.6
        color:                  qgcPal.windowCard
        border.color:           qgcPal.glassBorder

        RowLayout {
            id:             stepperRow
            anchors.fill:   parent
            spacing:        0

            StepButton {
                text:       "-"
                iconSource: "/qmlimages/SetMinus.svg"
                onClicked: {
                    if (root.fact.value > root.fact.min) {
                        root.fact.value = root.fact.value - root.step
                    }
                }
            }

            Rectangle { Layout.fillHeight: true; Layout.preferredWidth: 1; color: qgcPal.borderSubtle }

            QGCLabel {
                id:                     valueLabel
                Layout.preferredWidth:  ScreenTools.defaultFontPixelWidth * 8
                text:                   root.fact.valueString
                font.family:            ScreenTools.numericFontFamily
                font.weight:            Font.DemiBold
                horizontalAlignment:    Text.AlignHCenter
            }

            Rectangle { Layout.fillHeight: true; Layout.preferredWidth: 1; color: qgcPal.borderSubtle }

            StepButton {
                text:       "+"
                iconSource: "/qmlimages/SetPlus.svg"
                onClicked: {
                    if (root.fact.value < root.fact.max) {
                        root.fact.value = root.fact.value + root.step
                    }
                }
            }
        }
    }

    component StepButton: AbstractButton {
        id: stepButton

        property string iconSource

        Layout.fillHeight:      true
        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 2.1
        hoverEnabled:           !ScreenTools.isMobile
        Accessible.name:        text

        background: Rectangle {
            radius: ScreenTools.defaultFontPixelHeight * 0.6
            color:  stepButton.pressed ? qgcPal.windowInset : (stepButton.hovered ? qgcPal.windowPanel : "transparent")
        }

        contentItem: Item {
            QGCColoredImage {
                anchors.centerIn:   parent
                width:              ScreenTools.defaultFontPixelHeight * 0.85
                height:             width
                sourceSize.height:  height
                source:             stepButton.iconSource
                color:              stepButton.enabled ? qgcPal.textSecondary : qgcPal.textTertiary
            }
        }
    }
}
