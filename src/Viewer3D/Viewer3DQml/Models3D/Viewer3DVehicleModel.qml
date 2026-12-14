import QtPositioning
import QtQuick
import QtQuick3D

import QGroundControl
import QGroundControl.Controls
import QGroundControl.Viewer3D

/// A vehicle in the 3D scene: placed and turned from its telemetry, drawn as the aircraft it is. Fixed-wing vehicles
/// are drawn as the simulator's airframe when they are simulated, and as the Albatross otherwise.
Node {
    id: body

    function finiteOr(value, fallback) {
        return Number.isFinite(value) ? value : fallback;
    }

    property int _angleAnimationDuration: 100
    property int _poseAnimationDuration: 200
    property double altitudeBias: 0
    property var gpsRef: QtPositioning.coordinate(0, 0, 0)
    property double heading: vehicle ? finiteOr(vehicle.heading.value, 0) : 0
    property double pitch: vehicle ? finiteOr(vehicle.pitch.value, 0) : 0
    property double pose_x: finiteOr(geo2Enu.localCoordinate.x, 0) * 10
    property double pose_y: finiteOr(geo2Enu.localCoordinate.y, 0) * 10
    // Scene coordinates are meters - use rawValue since cooked value follows the user's units setting
    property double pose_z: (finiteOr((vehicle ? vehicle.altitudeRelative.rawValue : 0), 0) + altitudeBias) * 10
    property double roll: vehicle ? finiteOr(vehicle.roll.value, 0) : 0
    property var vehicle

    readonly property bool _fixedWing: vehicle ? vehicle.fixedWing : false
    readonly property string _airframe: _fixedWing ? QGroundControl.simulatorAirframeId(vehicle) : ""

    rotation: Quaternion.fromEulerAngles(Qt.vector3d(0, 0, (90 - body.heading)))

    Behavior on rotation {
        QuaternionAnimation {
            duration: _angleAnimationDuration
            easing.amplitude: 3.0
            easing.period: 2.0
            easing.type: Easing.Linear
        }
    }

    Viewer3DGeoCoordinateType {
        id: geo2Enu

        coordinate: vehicle ? vehicle.coordinate : QtPositioning.coordinate(0, 0, 0)
        gpsRef: body.gpsRef
    }

    Node {
        id: labelText

        eulerRotation.x: 90
        position.x: -10
        position.z: 30

        // Plain Text instead of QGCLabel: QGCLabel sets font.pointSize, which
        // conflicts with the explicit pixelSize needed for 3D scene scaling.
        Text {
            color: "red"
            font.family: ScreenTools.normalFontFamily
            font.pixelSize: 25
            text: vehicle ? Number(vehicle.id) : ""
        }
    }

    position: Qt.vector3d(body.pose_x, body.pose_y, body.pose_z)

    Behavior on position {
        Vector3dAnimation {
            duration: _poseAnimationDuration
            easing.type: Easing.Linear
        }
    }

    // Body frame inside: x forward, y left, z up
    Node {
        id: rollPitchRotationNode

        rotation: Quaternion.fromEulerAngles(Qt.vector3d(body.roll, -body.pitch, 0))

        Behavior on rotation {
            QuaternionAnimation {
                duration: _angleAnimationDuration
                easing.amplitude: 3.0
                easing.period: 2.0
                easing.type: Easing.Linear
            }
        }

        Loader3D {
            sourceComponent: !body._fixedWing ? quadcopter : (body._airframe === "mq9" ? reaper : albatross)
        }
    }

    Component {
        id: quadcopter

        DroneModelDjiF450 { vehicle: body.vehicle }
    }

    Component {
        id: albatross

        AircraftModelAlbatross { vehicle: body.vehicle }
    }

    Component {
        id: reaper

        AircraftModelMQ9 { vehicle: body.vehicle }
    }
}
