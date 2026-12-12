import QtQuick

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

// Bottom of the Fly view: the flight actions as a labelled bar, centred over the map
Item {
    id: root

    property real maxWidth: Number.MAX_VALUE

    implicitWidth:  actionBar.width
    implicitHeight: actionBar.height

    FlyViewToolStrip {
        id:         actionBar
        horizontal: true
        maxWidth:   root.maxWidth
    }
}
