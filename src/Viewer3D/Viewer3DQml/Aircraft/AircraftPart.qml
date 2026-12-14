import QtQuick
import QtQuick3D

/// One built-in shape of an aircraft, sized and placed in meters in the aircraft's frame: x forward, y left, z up.
/// Cylinders and cones run along their y axis. The scene draws 10 units to the meter and the built-in meshes are
/// 100 units across.
Model {
    id: root

    property vector3d at: Qt.vector3d(0, 0, 0)  ///< Center, meters
    property vector3d size: Qt.vector3d(1, 1, 1)  ///< Extent along each local axis, meters
    property color color: "white"
    property real metalness: 0.1
    property real roughness: 0.5

    position: Qt.vector3d(at.x * 10, at.y * 10, at.z * 10)
    scale: Qt.vector3d(size.x / 10, size.y / 10, size.z / 10)

    materials: PrincipledMaterial {
        baseColor: root.color
        metalness: root.metalness
        roughness: root.roughness
    }
}
