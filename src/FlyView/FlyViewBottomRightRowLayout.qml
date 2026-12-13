import QtQuick

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

// Bottom of the Fly view: the flight actions as a labelled bar, centred over the map
Item {
    id: root

    property real maxWidth: Number.MAX_VALUE

    // Nothing at all when no action applies, such as a disarmed boat, rather than an empty bar
    implicitWidth:  actionBar.visible ? actionBar.width : 0
    implicitHeight: actionBar.visible ? actionBar.height : 0

    FlyViewToolStrip {
        id:         actionBar
        horizontal: true
        maxWidth:   root.maxWidth
        visible:    hasVisibleButtons
    }
}
