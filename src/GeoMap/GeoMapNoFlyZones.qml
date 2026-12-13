import QtQuick

import QGroundControl
import QGroundControl.Controls
import QGroundControl.GeoMap

/// The zones of a NoFlyZones: a circle of the distance kept from each airport (red) or seaport (blue), with its name in
/// the middle
Item {
    id: root

    property var scene
    property var surfaceModel
    property var noFlyZones                     ///< NoFlyZones

    readonly property color _zoneColor: noFlyZones && noFlyZones.kind === NoFlyZones.Seaports ? "#3b82f6" : "#ef4444"

    Repeater {
        model: root.noFlyZones && root.noFlyZones.enabled ? root.noFlyZones.zones : []

        Item {
            required property var modelData

            GeoMapCircle {
                scene: root.scene
                surfaceModel: root.surfaceModel
                center: modelData.coordinate
                radiusMeters: modelData.radius
                strokeColor: Qt.alpha(root._zoneColor, 0.8)
                strokeWidth: 2
                fillColor: Qt.alpha(root._zoneColor, 0.1)
            }

            GeoMapItem {
                scene: root.scene
                surfaceModel: root.surfaceModel
                coordinate: modelData.coordinate
                width: zoneLabel.implicitWidth
                height: zoneLabel.implicitHeight
                anchorPoint: Qt.point(width / 2, height / 2)

                QGCLabel {
                    id: zoneLabel
                    color: "white"
                    style: Text.Outline
                    styleColor: "black"
                    font.pointSize: ScreenTools.smallFontPointSize
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.code !== "" && modelData.code !== modelData.name
                          ? modelData.name + "\n" + modelData.code : modelData.name
                }
            }
        }
    }
}
