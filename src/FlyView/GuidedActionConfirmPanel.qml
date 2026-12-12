import QtQuick

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

/// Confirmation for a pending guided action, floating at the top of the map, with the action's result message below
Item {
    id: control

    required property var guidedController
    required property var guidedValueSlider

    readonly property real _margins: ScreenTools.defaultFontPixelHeight * 0.5

    implicitWidth:  confirmCapsule.width
    implicitHeight: confirmCapsule.height

    QGCPalette { id: qgcPal }

    GlassPanel {
        id:         confirmCapsule
        width:      guidedActionConfirm.width + ScreenTools.defaultFontPixelWidth * 3
        height:     ScreenTools.defaultFontPixelHeight * 3.25
        radius:     ScreenTools.defaultFontPixelHeight * 0.875
        strong:     true
        // Always present: the confirmation shows and hides itself, and a hidden parent would keep it hidden
        opacity:    guidedActionConfirm.visible ? 1 : 0

        GuidedActionConfirm {
            id:                 guidedActionConfirm
            anchors.centerIn:   parent
            height:             parent.height - ScreenTools.defaultFontPixelHeight * 0.75
            guidedController:   control.guidedController
            guidedValueSlider:  control.guidedValueSlider
            messageDisplay:     guidedActionMessageDisplay
        }
    }

    // Outside the confirmation so its message can outlive the confirmation itself
    Rectangle {
        id:                         guidedActionMessageDisplay
        anchors.top:                confirmCapsule.bottom
        anchors.topMargin:          control._margins
        anchors.horizontalCenter:   confirmCapsule.horizontalCenter
        width:                      messageLabel.contentWidth + (control._margins * 2)
        height:                     messageLabel.contentHeight + (control._margins * 2)
        color:                      qgcPal.glassStrong
        border.color:               qgcPal.glassBorder
        radius:                     ScreenTools.defaultFontPixelHeight * 0.6
        visible:                    guidedActionConfirm.visible

        QGCLabel {
            id:         messageLabel
            x:          control._margins
            y:          control._margins
            width:      ScreenTools.defaultFontPixelWidth * 30
            wrapMode:   Text.WordWrap
            text:       guidedActionConfirm.message
        }

        PropertyAnimation {
            id:         messageOpacityAnimation
            target:     guidedActionMessageDisplay
            property:   "opacity"
            from:       1
            to:         0
            duration:   500
        }

        Timer {
            id:             messageFadeTimer
            interval:       4000
            onTriggered:    messageOpacityAnimation.start()
        }
    }
}
