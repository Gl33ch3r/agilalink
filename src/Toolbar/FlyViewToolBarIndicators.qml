import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.Toolbar

// Status pills: battery, GPS and link first, then the remaining indicators
RowLayout {
    objectName: "flyViewToolBarIndicators"
    spacing:    ScreenTools.defaultFontPixelWidth

    property real pillHeight:       ScreenTools.defaultFontPixelHeight * 2.25
    property real segmentPadding:   ScreenTools.defaultFontPixelHeight * 0.75

    // Icon-only indicators fill their height, so inset them as the original toolbar did
    property real _iconMargins:     pillHeight * 0.24
    property var _activeVehicle:    QGroundControl.multiVehicleManager.activeVehicle
    property var _indicators:       _orderedIndicators(QGroundControl.corePlugin.toolBarIndicators,
                                                       _activeVehicle ? _activeVehicle.toolIndicators : [])

    readonly property var _leadingIndicators: [ "BatteryIndicator.qml", "GPSIndicator.qml", "TelemetryRSSIIndicator.qml" ]

    function _orderedIndicators(appIndicators, vehicleIndicators) {
        const all = []
        for (let i = 0; i < appIndicators.length; i++) {
            all.push(appIndicators[i])
        }
        for (let i = 0; i < vehicleIndicators.length; i++) {
            all.push(vehicleIndicators[i])
        }
        const rank = (url) => {
            const index = _leadingIndicators.findIndex(name => url.toString().endsWith(name))
            return index === -1 ? _leadingIndicators.length : index
        }
        // Array.sort is stable, so the remaining indicators keep their original order
        return all.sort((a, b) => rank(a) - rank(b))
    }

    QGCPalette { id: qgcPal }

    Repeater {
        model: _indicators

        Rectangle {
            required property var modelData

            Layout.preferredHeight: pillHeight
            Layout.preferredWidth:  indicatorLoader.width + segmentPadding * 2
            radius:                 height / 2
            color:                  qgcPal.windowPanel
            border.color:           qgcPal.borderSubtle
            visible:                indicatorLoader.item ? indicatorLoader.item.showIndicator : false

            // The Loader has no explicit width so it follows the indicator's own width
            Loader {
                id:                     indicatorLoader
                x:                      segmentPadding
                anchors.top:            parent.top
                anchors.bottom:         parent.bottom
                anchors.topMargin:      _iconMargins
                anchors.bottomMargin:   _iconMargins
                source:                 modelData
            }
        }
    }
}
