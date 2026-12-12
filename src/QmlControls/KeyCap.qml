import QtQuick

import QGroundControl
import QGroundControl.Controls

/// Keyboard shortcut hint, drawn as a small key
Rectangle {
    id: control

    property alias text: keyLabel.text

    implicitWidth:  keyLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 1.2
    implicitHeight: keyLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.2
    radius:         ScreenTools.defaultFontPixelHeight * 0.35
    color:          qgcPal.windowCard
    border.color:   qgcPal.glassBorder

    QGCPalette { id: qgcPal }

    QGCLabel {
        id:                 keyLabel
        anchors.centerIn:   parent
        color:              qgcPal.textSecondary
        font.pointSize:     ScreenTools.smallFontPointSize
        font.weight:        Font.Medium
    }
}
