import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

AbstractButton   {
    id:         control
    checkable:  true
    padding:    0

    property int  _sliderInset:     3
    property bool _showHighlight:   enabled && (pressed || checked)
    property real _labelSpacing:    ScreenTools.defaultFontPixelWidth
    property color textColor:       qgcPal.textPrimary

    QGCPalette { id: qgcPal; colorGroupEnabled: control.enabled }

    // The label wraps only when the control is narrower than its single-line width
    contentItem: Item {
        implicitWidth:  (label.visible ? label.implicitWidth + control._labelSpacing : 0) + indicator.width
        implicitHeight: label.contentHeight

        QGCLabel {
            id:             label
            objectName:     "checkBoxSlider_label"
            anchors.left:   parent.left
            width:          Math.max(0, parent.width - indicator.width - control._labelSpacing)
            text:           visible ? control.text : "X"
            color:          control.textColor
            wrapMode:       Text.WordWrap
            visible:        control.text !== ""
        }

        Rectangle {
            id:                     indicator
            objectName:             "checkBoxSlider_indicator"
            anchors.right:          parent.right
            anchors.verticalCenter: parent.verticalCenter
            height:                 ScreenTools.defaultFontPixelHeight * 1.4
            width:                  height * 1.7
            radius:                 height / 2
            color:                  qgcPal.windowInset
            border.width:           1
            border.color:           checked ? "transparent" : qgcPal.glassBorder

            // On: the accent gradient fills the track
            Rectangle {
                anchors.fill:   parent
                radius:         parent.radius
                gradient:       AccentGradient { }
                opacity:        _showHighlight ? 1 : control.enabled && control.hovered ? .25 : 0
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x:                      checked ? indicator.width - width - _sliderInset : _sliderInset
                height:                 parent.height - (_sliderInset * 2)
                width:                  height
                radius:                 height / 2
                color:                  checked ? qgcPal.accentText : qgcPal.textSecondary

                Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
        }
    }
}
