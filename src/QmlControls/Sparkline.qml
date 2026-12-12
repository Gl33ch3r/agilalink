import QtQuick

import QGroundControl
import QGroundControl.Controls

/// Recent history of a value as a line over a fading area. Samples \a value once a second while \a active.
/// Meant for the bottom edge of a tile, so the area is clipped to the tile's rounded bottom corners.
Canvas {
    id: control

    property real   value:          NaN
    property bool   active:         true
    property color  lineColor:      QGroundControl.globalPalette.accent
    property int    sampleCount:    60
    property real   cornerRadius:   0

    property var _samples: []

    function _sample() {
        if (isNaN(value)) {
            return
        }
        const samples = _samples.slice(-(sampleCount - 1))
        samples.push(value)
        _samples = samples
        requestPaint()
    }

    onActiveChanged: {
        _samples = []
        requestPaint()
    }
    onLineColorChanged: requestPaint()

    Timer {
        interval:           1000
        running:            control.active && control.visible
        repeat:             true
        triggeredOnStart:   true
        onTriggered:        control._sample()
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const samples = _samples
        if (samples.length < 2 || !(width >= 2) || !(height >= 2)) {
            return
        }
        let min = Math.min.apply(null, samples)
        let max = Math.max.apply(null, samples)
        // A flat line sits mid-height rather than on the floor
        if (max - min < 1e-6) {
            min -= 1
            max += 1
        }
        const top = height * 0.12
        const step = width / (sampleCount - 1)
        const x0 = width - (samples.length - 1) * step
        const yFor = (v) => top + (1 - (v - min) / (max - min)) * (height - top)

        const r = Math.min(cornerRadius, height / 2)
        ctx.beginPath()
        ctx.moveTo(0, 0)
        ctx.lineTo(width, 0)
        ctx.lineTo(width, height - r)
        ctx.arcTo(width, height, width - r, height, r)
        ctx.lineTo(r, height)
        ctx.arcTo(0, height, 0, height - r, r)
        ctx.closePath()
        ctx.clip()

        ctx.beginPath()
        ctx.moveTo(x0, yFor(samples[0]))
        for (let i = 1; i < samples.length; i++) {
            ctx.lineTo(x0 + i * step, yFor(samples[i]))
        }
        ctx.lineWidth = 2
        ctx.lineJoin = "round"
        ctx.strokeStyle = lineColor
        ctx.stroke()

        ctx.lineTo(width, height)
        ctx.lineTo(x0, height)
        ctx.closePath()
        const fill = ctx.createLinearGradient(0, 0, 0, height)
        fill.addColorStop(0, Qt.alpha(lineColor, 0.32))
        fill.addColorStop(1, Qt.alpha(lineColor, 0))
        ctx.fillStyle = fill
        ctx.fill()
    }
}
