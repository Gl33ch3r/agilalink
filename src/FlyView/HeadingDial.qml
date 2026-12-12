import QtQuick

import QGroundControl
import QGroundControl.Controls

/// Round heading dial over the map: the card turns with the vehicle under a fixed lubber mark, with the heading and
/// its compass point in the middle
GlassPanel {
    id: control

    property var vehicle: QGroundControl.multiVehicleManager.activeVehicle

    readonly property real _heading: vehicle && !isNaN(vehicle.heading.rawValue) ? vehicle.heading.rawValue : NaN

    function _compassPoint(heading) {
        const points = [qsTr("N"), qsTr("NE"), qsTr("E"), qsTr("SE"), qsTr("S"), qsTr("SW"), qsTr("W"), qsTr("NW")]
        return points[Math.round(heading / 45) % 8]
    }

    implicitWidth:  ScreenTools.defaultFontPixelHeight * 7.5
    implicitHeight: implicitWidth
    radius:         width / 2
    visible:        !!vehicle

    on_HeadingChanged: card.requestPaint()

    QGCPalette {
        id: qgcPal
        onPaletteChanged: card.requestPaint()
    }

    Canvas {
        id:                 card
        anchors.fill:       parent
        anchors.margins:    ScreenTools.defaultFontPixelHeight * 0.5

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const size = Math.min(width, height)
            if (!(size >= 8)) {
                return
            }
            const r = size / 2
            ctx.translate(width / 2, height / 2)

            ctx.strokeStyle = qgcPal.glassBorder
            ctx.lineWidth = 1
            ctx.beginPath(); ctx.arc(0, 0, r - 0.5, 0, 2 * Math.PI); ctx.stroke()

            ctx.rotate(-(isNaN(control._heading) ? 0 : control._heading) * Math.PI / 180)
            ctx.strokeStyle = Qt.alpha(qgcPal.textPrimary, 0.4)
            for (let deg = 0; deg < 360; deg += 45) {
                const major = deg % 90 === 0
                ctx.lineWidth = major ? 1.5 : 1
                ctx.save()
                ctx.rotate(deg * Math.PI / 180)
                ctx.beginPath(); ctx.moveTo(0, -r + 2); ctx.lineTo(0, -r + (major ? r * 0.15 : r * 0.08)); ctx.stroke()
                ctx.restore()
            }
            ctx.fillStyle = qgcPal.errorText
            ctx.textAlign = "center"
            ctx.textBaseline = "middle"
            ctx.font = "700 " + Math.round(r * 0.22) + "px '" + ScreenTools.normalFontFamily + "'"
            ctx.fillText(qsTr("N"), 0, -r * 0.66)
        }
    }

    // Lubber mark: the vehicle's heading on the card
    Canvas {
        anchors.horizontalCenter:   parent.horizontalCenter
        anchors.top:                parent.top
        anchors.topMargin:          ScreenTools.defaultFontPixelHeight * 0.3
        width:                      ScreenTools.defaultFontPixelHeight * 0.7
        height:                     ScreenTools.defaultFontPixelHeight * 0.6

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = qgcPal.accentAlt
            ctx.beginPath(); ctx.moveTo(width / 2, 0); ctx.lineTo(width, height); ctx.lineTo(0, height); ctx.closePath()
            ctx.fill()
        }
    }

    Column {
        anchors.centerIn:           parent
        anchors.verticalCenterOffset: ScreenTools.defaultFontPixelHeight * 0.3
        spacing:                    0

        QGCLabel {
            anchors.horizontalCenter:   parent.horizontalCenter
            text:                       isNaN(control._heading) ? "--" : String(Math.round(control._heading) % 360).padStart(3, "0") + "°"
            font.family:                ScreenTools.numericFontFamily
            font.weight:                Font.DemiBold
            font.pointSize:             ScreenTools.defaultFontPointSize * 1.35
        }

        QGCLabel {
            anchors.horizontalCenter:   parent.horizontalCenter
            text:                       isNaN(control._heading) ? "" : control._compassPoint(control._heading)
            color:                      qgcPal.textSecondary
            font.pointSize:             ScreenTools.smallFontPointSize * 0.85
        }
    }
}
