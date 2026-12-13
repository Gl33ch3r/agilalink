import QtQuick
import QtQuick.Shapes

import QGroundControl
import QGroundControl.Controls
import QGroundControl.GeoMap

/// A ship heard over AIS: a hull pointing where it heads, a line showing where it will be in kVectorSeconds, and its
/// name with its speed. Drawn red while it is an alert.
Item {
    id: root

    property var scene
    property var surfaceModel
    property var vessel                         ///< AISVessel
    property real size: ScreenTools.defaultFontPixelHeight * 1.6

    /// The marker's item, for placing a panel next to it
    readonly property alias markerItem: hullItem

    signal clicked()

    readonly property int    kVectorSeconds: 360
    readonly property color  _color: vessel && vessel.alert ? "#ef4444" : "#22d3ee"
    readonly property real   _direction: !vessel ? 0 : (!isNaN(vessel.heading) ? vessel.heading : (!isNaN(vessel.course) ? vessel.course : 0))
    readonly property var    _camera: scene ? scene.camera : null
    readonly property bool   _moving: !!vessel && !isNaN(vessel.speed) && !isNaN(vessel.course) && vessel.speed > 0.3

    // Where the ship will be if it keeps its course and speed
    GeoMapProjectedPath {
        id: vectorPath
        scene: root.scene
        surfaceModel: root.surfaceModel
        coordinates: root.visible && root._moving && root.vessel.coordinate.isValid
                     ? [root.vessel.coordinate, root.vessel.coordinate.atDistanceAndAzimuth(root.vessel.speed * root.kVectorSeconds, root.vessel.course)]
                     : []
    }

    Shape {
        visible: vectorPath.projected && root._moving

        ShapePath {
            strokeColor: Qt.alpha(root._color, 0.85)
            strokeWidth: 2
            strokeStyle: ShapePath.DashLine
            dashPattern: [3, 3]
            fillColor: "transparent"
            PathPolyline { path: vectorPath.screenPoints }
        }
    }

    GeoMapItem {
        id: hullItem
        objectName: "aisVesselMarker"
        visible: root.visible && !!root.vessel && root.vessel.coordinate.isValid
        scene: root.scene
        surfaceModel: root.surfaceModel
        coordinate: root.vessel ? root.vessel.coordinate : undefined
        width: root.size
        height: root.size
        anchorPoint: Qt.point(width / 2, height / 2)

        // The hull, bow up, turned to the ship's heading on the screen
        Shape {
            anchors.fill: parent
            rotation: root._direction + (root._camera ? root._camera.heading : 0)
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: "#0b0e12"
                strokeWidth: 1.5
                fillColor: root._color
                startX: root.size * 0.5;  startY: root.size * 0.04
                PathQuad { x: root.size * 0.78; y: root.size * 0.45; controlX: root.size * 0.78; controlY: root.size * 0.18 }
                PathLine { x: root.size * 0.72; y: root.size * 0.96 }
                PathLine { x: root.size * 0.28; y: root.size * 0.96 }
                PathLine { x: root.size * 0.22; y: root.size * 0.45 }
                PathQuad { x: root.size * 0.5;  y: root.size * 0.04; controlX: root.size * 0.22; controlY: root.size * 0.18 }
            }
        }

        GeoMapMarkerMouseArea {
            // A little larger than the hull, so it is easy to hit on a touch screen
            anchors.fill: parent
            anchors.margins: -root.size * 0.3
            marker: hullItem
            cursorShape: Qt.PointingHandCursor
            onMarkerClicked: root.clicked()
        }

        QGCLabel {
            anchors.top: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter
            color: "white"
            style: Text.Outline
            styleColor: "black"
            font.pointSize: ScreenTools.smallFontPointSize
            text: {
                if (!root.vessel) {
                    return ""
                }
                const speed = isNaN(root.vessel.speed) ? "" : "\n" + (root.vessel.speed * 1.943844).toFixed(1) + " " + qsTr("kn")
                return root.vessel.label + speed
            }
        }
    }
}
