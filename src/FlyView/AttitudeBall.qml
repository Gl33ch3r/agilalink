import QtQuick

import QGroundControl
import QGroundControl.Controls

/// Attitude indicator for the flight strip: sky and ground split by the horizon, rotated by roll and shifted by pitch,
/// under a fixed aircraft symbol
Item {
    id: control

    property var vehicle: null

    readonly property real _roll:   vehicle ? vehicle.roll.rawValue : 0
    readonly property real _pitch:  vehicle ? vehicle.pitch.rawValue : 0

    implicitWidth:  ScreenTools.defaultFontPixelHeight * 6
    implicitHeight: implicitWidth

    // Attitude arrives many times a second: repaint at most every 50 ms so the canvas does not load the UI thread
    on_RollChanged:  repaintTimer.start()
    on_PitchChanged: repaintTimer.start()

    Timer {
        id:         repaintTimer
        interval:   50
        onTriggered: canvas.requestPaint()
    }

    QGCPalette {
        id: qgcPal
        onPaletteChanged: canvas.requestPaint()
    }

    Canvas {
        id:             canvas
        anchors.fill:   parent

        onPaint: {
            const ctx = getContext("2d")
            const size = Math.min(width, height)
            ctx.reset()
            // Before layout the canvas has no size, and a negative arc radius gives the painter invalid points
            if (!(size >= 4)) {
                return
            }
            const r = size / 2
            const ring = Math.max(1, size * 0.018)
            // Pitch scale: the ball's radius spans 45 degrees of pitch
            const pitchPx = (isNaN(control._pitch) ? 0 : control._pitch) * (r / 45)
            const roll = isNaN(control._roll) ? 0 : control._roll

            ctx.save()
            ctx.translate(width / 2, height / 2)
            ctx.beginPath()
            ctx.arc(0, 0, r - ring / 2, 0, 2 * Math.PI)
            ctx.clip()

            ctx.rotate(-roll * Math.PI / 180)
            ctx.translate(0, pitchPx)
            const sky = ctx.createLinearGradient(0, -r, 0, 0)
            sky.addColorStop(0, qgcPal.attitudeSky)
            sky.addColorStop(1, Qt.lighter(qgcPal.attitudeSky, 1.35))
            ctx.fillStyle = sky
            ctx.fillRect(-size, -size * 2, size * 2, size * 2)
            const ground = ctx.createLinearGradient(0, 0, 0, r)
            ground.addColorStop(0, qgcPal.attitudeGround)
            ground.addColorStop(1, Qt.darker(qgcPal.attitudeGround, 1.5))
            ctx.fillStyle = ground
            ctx.fillRect(-size, 0, size * 2, size * 2)

            ctx.strokeStyle = qgcPal.mapWidgetBorderLight
            ctx.lineWidth = Math.max(1, size * 0.02)
            ctx.beginPath(); ctx.moveTo(-size, 0); ctx.lineTo(size, 0); ctx.stroke()

            // Pitch ladder every 10 degrees
            ctx.lineWidth = Math.max(1, size * 0.013)
            ctx.globalAlpha = 0.85
            for (let deg = -30; deg <= 30; deg += 10) {
                if (deg === 0) {
                    continue
                }
                const y = -deg * (r / 45)
                const half = (deg % 20 === 0) ? r * 0.4 : r * 0.25
                ctx.beginPath(); ctx.moveTo(-half, y); ctx.lineTo(half, y); ctx.stroke()
            }
            ctx.restore()

            // Fixed aircraft symbol and outer ring
            ctx.save()
            ctx.translate(width / 2, height / 2)
            ctx.strokeStyle = qgcPal.alertBackground
            ctx.lineWidth = Math.max(2, size * 0.035)
            ctx.lineJoin = "round"
            ctx.lineCap = "round"
            ctx.beginPath()
            ctx.moveTo(-r * 0.55, r * 0.03)
            ctx.lineTo(-r * 0.18, r * 0.03)
            ctx.lineTo(0, r * 0.18)
            ctx.lineTo(r * 0.18, r * 0.03)
            ctx.lineTo(r * 0.55, r * 0.03)
            ctx.stroke()

            ctx.strokeStyle = Qt.alpha(qgcPal.textPrimary, 0.25)
            ctx.lineWidth = ring
            ctx.beginPath()
            ctx.arc(0, 0, r - ring / 2, 0, 2 * Math.PI)
            ctx.stroke()
            ctx.restore()
        }
    }
}
