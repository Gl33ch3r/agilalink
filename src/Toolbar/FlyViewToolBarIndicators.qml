import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.Toolbar

// Status rail readouts after flight mode and motors: battery, GPS and link first, then the remaining indicators
RowLayout {
    objectName: "flyViewToolBarIndicators"
    spacing:    0

    property real segmentPadding: ScreenTools.defaultFontPixelWidth * 1.75

    // Icon-only indicators fill their height, so inset them as the original toolbar did
    property real _iconMargins:     ScreenTools.defaultFontPixelHeight * 0.66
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

        RowLayout {
            required property var modelData

            Layout.fillHeight:  true
            spacing:            0
            visible:            indicatorLoader.item ? indicatorLoader.item.showIndicator : false

            Rectangle {
                Layout.fillHeight:      true
                Layout.topMargin:       ScreenTools.defaultFontPixelHeight * 0.6
                Layout.bottomMargin:    ScreenTools.defaultFontPixelHeight * 0.6
                Layout.preferredWidth:  1
                color:                  qgcPal.borderSubtle
            }

            // The Loader has no explicit width so it follows the indicator's own width
            Item {
                Layout.fillHeight:  true
                Layout.leftMargin:  segmentPadding
                Layout.rightMargin: segmentPadding
                implicitWidth:      indicatorLoader.width

                Loader {
                    id:                     indicatorLoader
                    anchors.top:            parent.top
                    anchors.bottom:         parent.bottom
                    anchors.topMargin:      _iconMargins
                    anchors.bottomMargin:   _iconMargins
                    source:                 modelData
                }
            }
        }
    }
}
