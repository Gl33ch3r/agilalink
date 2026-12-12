import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Status capsule chip: an icon and value row. The label names the chip for accessibility; the icon carries it visually.
RowLayout {
    id: control

    property string label

    spacing:            ScreenTools.defaultFontPixelWidth * 0.6
    Accessible.name:    label
}
