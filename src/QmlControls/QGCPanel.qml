import QtQuick
import QtQuick.Effects

import QGroundControl
import QGroundControl.Controls

/// Floating surface used for panels drawn over the map: rounded, bordered and lifted by a soft shadow.
Rectangle {
    property bool showShadow: true

    color:          qgcPal.windowPanel
    radius:         ScreenTools.defaultFontPixelHeight * 0.75
    border.color:   qgcPal.borderSubtle
    border.width:   1

    layer.enabled:  showShadow
    layer.effect:   MultiEffect {
        shadowEnabled:          true
        shadowColor:            "#5014202B"
        shadowBlur:             0.6
        shadowVerticalOffset:   ScreenTools.defaultFontPixelHeight * 0.3
        autoPaddingEnabled:     true
    }

    QGCPalette { id: qgcPal }
}
