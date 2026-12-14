import QtQuick
import QtQuick3D

/// Albatross UAS, true size: a 3 m high wing on a pod, twin tail booms and a pusher propeller
Node {
    id: root

    property var vehicle: null

    readonly property color _body: "#f2f2f2"
    readonly property color _dark: "#3a3f44"
    readonly property color _accent: "#e8601c"

    objectName: "viewer3DModelAlbatross"

    // Pod
    AircraftPart { source: "#Cylinder"; eulerRotation.z: 90; at: Qt.vector3d(0.05, 0, 0); size: Qt.vector3d(0.18, 1.1, 0.18); color: root._body }
    AircraftPart { source: "#Sphere"; at: Qt.vector3d(0.6, 0, 0); size: Qt.vector3d(0.32, 0.18, 0.18); color: root._body }

    // Wing, with coloured tips
    AircraftPart { source: "#Cube"; at: Qt.vector3d(0, 0, 0.1); size: Qt.vector3d(0.3, 2.7, 0.04); color: root._body }
    AircraftPart { source: "#Cube"; at: Qt.vector3d(0, 1.425, 0.1); size: Qt.vector3d(0.26, 0.15, 0.04); color: root._accent }
    AircraftPart { source: "#Cube"; at: Qt.vector3d(0, -1.425, 0.1); size: Qt.vector3d(0.26, 0.15, 0.04); color: root._accent }

    // Tail booms
    AircraftPart { source: "#Cylinder"; eulerRotation.z: 90; at: Qt.vector3d(-0.55, 0.45, 0.08); size: Qt.vector3d(0.04, 1.1, 0.04); color: root._dark }
    AircraftPart { source: "#Cylinder"; eulerRotation.z: 90; at: Qt.vector3d(-0.55, -0.45, 0.08); size: Qt.vector3d(0.04, 1.1, 0.04); color: root._dark }

    // Tail: a stabilizer between the booms and a fin on each
    AircraftPart { source: "#Cube"; at: Qt.vector3d(-1.05, 0, 0.08); size: Qt.vector3d(0.16, 0.96, 0.02); color: root._body }
    AircraftPart { source: "#Cube"; at: Qt.vector3d(-1.05, 0.45, 0.19); size: Qt.vector3d(0.18, 0.02, 0.22); color: root._body }
    AircraftPart { source: "#Cube"; at: Qt.vector3d(-1.05, -0.45, 0.19); size: Qt.vector3d(0.18, 0.02, 0.22); color: root._body }

    // Camera under the nose
    AircraftPart { source: "#Sphere"; at: Qt.vector3d(0.42, 0, -0.1); size: Qt.vector3d(0.08, 0.08, 0.08); color: root._dark }

    AircraftPropeller {
        at: Qt.vector3d(-0.53, 0, 0)
        diameter: 0.38
        armed: root.vehicle ? root.vehicle.armed : false
        flying: root.vehicle ? root.vehicle.airborne : false
    }
}
