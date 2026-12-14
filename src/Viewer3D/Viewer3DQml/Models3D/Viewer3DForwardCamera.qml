import QtQuick3D

/// A camera which looks along its parent's x axis with its z axis up, as in the aircraft body frame. A Qt Quick 3D
/// camera itself looks along its -z axis with its y axis up.
Node {
    id: root

    property alias clipNear: camera.clipNear
    property alias clipFar: camera.clipFar
    property alias fieldOfView: camera.fieldOfView
    readonly property alias camera: camera

    eulerRotation.z: -90

    Node {
        eulerRotation.x: 90

        PerspectiveCamera {
            id: camera

            frustumCullingEnabled: true
        }
    }
}
