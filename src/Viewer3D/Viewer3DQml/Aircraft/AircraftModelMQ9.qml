import QtQuick
import QtQuick3D

/// MQ-9 Reaper, true size: 11 m long with a 20 m wing, a V-tail over a ventral fin, a chin sensor ball and a
/// three-blade pusher propeller
Node {
    id: root

    property var vehicle: null

    readonly property color _body: "#9aa3ab"
    readonly property color _dark: "#4a5056"

    objectName: "viewer3DModelMQ9"

    // Fuselage, the bulged nose and the tapering tail
    AircraftPart { source: "#Cylinder"; eulerRotation.z: 90; at: Qt.vector3d(0.5, 0, 0); size: Qt.vector3d(1.0, 8.5, 1.0); color: root._body }
    AircraftPart { source: "#Sphere"; at: Qt.vector3d(4.6, 0, 0.1); size: Qt.vector3d(2.4, 1.1, 1.25); color: root._body }
    AircraftPart { source: "#Cone"; eulerRotation.z: 90; at: Qt.vector3d(-4.2, 0, 0); size: Qt.vector3d(1.0, 1.6, 1.0); color: root._body }

    // Straight, slender wing
    AircraftPart { source: "#Cube"; at: Qt.vector3d(0.3, 0, 0.3); size: Qt.vector3d(1.2, 20, 0.18); color: root._body }

    // V-tail and ventral fin
    AircraftPart { source: "#Cube"; eulerRotation.x: 45; at: Qt.vector3d(-4.4, 0.9, 0.9); size: Qt.vector3d(1.0, 2.6, 0.08); color: root._body }
    AircraftPart { source: "#Cube"; eulerRotation.x: -45; at: Qt.vector3d(-4.4, -0.9, 0.9); size: Qt.vector3d(1.0, 2.6, 0.08); color: root._body }
    AircraftPart { source: "#Cube"; at: Qt.vector3d(-4.5, 0, -0.75); size: Qt.vector3d(0.9, 0.06, 1.1); color: root._body }

    // Sensor ball under the nose
    AircraftPart { source: "#Cylinder"; at: Qt.vector3d(3.7, 0, -0.5); size: Qt.vector3d(0.25, 0.3, 0.25); eulerRotation.x: 90; color: root._dark }
    AircraftPart { source: "#Sphere"; at: Qt.vector3d(3.7, 0, -0.8); size: Qt.vector3d(0.6, 0.6, 0.6); color: root._dark; metalness: 0.4; roughness: 0.2 }

    AircraftPropeller {
        at: Qt.vector3d(-5.3, 0, 0)
        diameter: 3.0
        blades: 3
        armed: root.vehicle ? root.vehicle.armed : false
        flying: root.vehicle ? root.vehicle.airborne : false
    }
}
