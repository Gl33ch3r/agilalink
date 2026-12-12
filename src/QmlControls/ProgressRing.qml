import QtQuick

import QGroundControl
import QGroundControl.Controls

/// A ring that fills clockwise from the top with the accent gradient, with optional text in the middle
Item {
    id: control

    property real   value:          0   ///< 0 to 1
    property real   thickness:      Math.max(2, width * 0.12)
    property string text
    property real   textPointSize:  ScreenTools.smallFontPointSize

    implicitWidth:  ScreenTools.defaultFontPixelHeight * 2
    implicitHeight: implicitWidth

    onValueChanged:     ring.requestPaint()
    onWidthChanged:     ring.requestPaint()
    onHeightChanged:    ring.requestPaint()

    Canvas {
        id:             ring
        anchors.fill:   parent

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const size = Math.min(width, height)
            if (size <= control.thickness * 2) {
                return
            }
            const center = size / 2
            const radius = center - control.thickness / 2
            const pal = QGroundControl.globalPalette
            ctx.lineWidth = control.thickness
            ctx.lineCap = "round"

            ctx.strokeStyle = pal.windowInset
            ctx.beginPath()
            ctx.arc(center, center, radius, 0, Math.PI * 2)
            ctx.stroke()

            const fraction = Math.max(0, Math.min(1, control.value))
            if (fraction > 0) {
                const gradient = ctx.createLinearGradient(0, 0, size, size)
                gradient.addColorStop(0, pal.accent)
                gradient.addColorStop(1, pal.accentAlt)
                ctx.strokeStyle = gradient
                ctx.beginPath()
                ctx.arc(center, center, radius, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * fraction)
                ctx.stroke()
            }
        }
    }

    QGCLabel {
        anchors.centerIn:   parent
        text:               control.text
        font.family:        ScreenTools.numericFontFamily
        font.weight:        Font.DemiBold
        font.pointSize:     control.textPointSize
        visible:            text !== ""
    }
}
