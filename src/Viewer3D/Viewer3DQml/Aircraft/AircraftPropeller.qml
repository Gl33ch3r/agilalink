import QtQuick
import QtQuick3D

/// A propeller turning about the aircraft's forward axis, faster in flight than when armed on the ground
Node {
    id: root

    property vector3d at: Qt.vector3d(0, 0, 0)  ///< Hub, meters
    property real diameter: 1
    property int blades: 2
    property color color: "#303030"
    property bool armed: false
    property bool flying: false

    position: Qt.vector3d(at.x * 10, at.y * 10, at.z * 10)

    Node {
        id: rotor

        NumberAnimation on eulerRotation.x {
            from: 0
            to: 360
            duration: root.flying ? 150 : 600
            loops: Animation.Infinite
            running: root.armed
        }

        Repeater3D {
            model: root.blades

            // Each blade turns about the hub, not about its own middle
            delegate: Node {
                required property int index

                eulerRotation.x: index * 360 / root.blades

                AircraftPart {
                    at: Qt.vector3d(0, root.diameter / 4, 0)
                    size: Qt.vector3d(root.diameter * 0.02, root.diameter / 2, root.diameter * 0.08)
                    source: "#Cube"
                    color: root.color
                }
            }
        }

        AircraftPart {
            eulerRotation.z: 90
            size: Qt.vector3d(root.diameter * 0.1, root.diameter * 0.12, root.diameter * 0.1)
            source: "#Cylinder"
            color: root.color
        }
    }
}
