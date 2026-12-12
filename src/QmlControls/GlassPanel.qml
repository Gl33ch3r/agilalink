import QtQuick
import QtQuick.Effects

import QGroundControl
import QGroundControl.Controls

/// Floating glass surface over the map: a translucent tint with a hairline edge, lifted by a soft shadow
Item {
    id: control

    property bool  strong:          false   ///< Denser tint, for small chips and labels that sit on busy imagery
    property color tint:            strong ? qgcPal.glassStrong : qgcPal.glass
    property color borderColor:     qgcPal.glassBorder
    property real  radius:          ScreenTools.defaultFontPixelHeight * 1.25
    property bool  showShadow:      true

    default property alias content: contentItem.data

    QGCPalette { id: qgcPal }

    RectangularShadow {
        anchors.fill:   parent
        radius:         control.radius
        blur:           ScreenTools.defaultFontPixelHeight * 1.5
        offset.y:       ScreenTools.defaultFontPixelHeight * 0.45
        color:          qgcPal.panelShadow
        visible:        control.showShadow
    }

    Rectangle {
        anchors.fill:   parent
        radius:         control.radius
        color:          control.tint
        border.color:   control.borderColor
        border.width:   1
    }

    Item {
        id:             contentItem
        anchors.fill:   parent
    }
}
