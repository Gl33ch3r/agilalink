import QtQuick

import QGroundControl
import QGroundControl.Controls

/// Rounds the corners of a full-bleed map (or video) into a tile. Anchor it to the map: it draws a ring in the
/// window color outside the tile's rounded outline, then the tile's hairline edge.
Rectangle {
    id: control

    property real tileRadius: ScreenTools.defaultFontPixelHeight * 1.125

    readonly property real _frameWidth: Math.ceil(tileRadius * 0.6)

    anchors.margins:    -_frameWidth
    radius:             tileRadius + _frameWidth
    color:              "transparent"
    border.color:       qgcPal.window
    border.width:       _frameWidth

    QGCPalette { id: qgcPal }

    Rectangle {
        anchors.fill:       parent
        anchors.margins:    control._frameWidth
        radius:             control.tileRadius
        color:              "transparent"
        border.color:       qgcPal.borderSubtle
    }
}
