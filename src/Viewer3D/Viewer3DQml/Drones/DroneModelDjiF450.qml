import QtQuick3D

import QGroundControl.Viewer3D

/// DJI F450 quadcopter, drawn about five times true size so it shows in the scene
Node {
    id: root

    property var vehicle: null

    objectName: "viewer3DModelF450"

    Node {
        eulerRotation {
            x: 90
        }

        Node {
            scale: Qt.vector3d(0.05, 0.05, 0.05)

            eulerRotation: Qt.vector3d(0, 90, 0)

            Node {
                eulerRotation: Qt.vector3d(0, 45, 0)
                position: Qt.vector3d(-640, -360, -155)

                // Arms
                DronePart { meshSource: "Djif450/DroneModel_arm_1/node.mesh"; baseColor: "white"; metalness: 0.2 }
                DronePart { meshSource: "Djif450/DroneModel_arm_2/node.mesh"; baseColor: "red"; metalness: 0.2 }
                DronePart { meshSource: "Djif450/DroneModel_arm_3/node.mesh"; baseColor: "red"; metalness: 0.2 }
                DronePart { meshSource: "Djif450/DroneModel_arm_4/node.mesh"; baseColor: "red"; metalness: 0.2 }

                // Motors
                DronePart { meshSource: "Djif450/DroneModel_BLDC_1/node.mesh"; baseColor: "black"; indexOfRefraction: 2.0; metalness: 0.9 }
                DronePart { meshSource: "Djif450/DroneModel_BLDC_2/node.mesh"; baseColor: "black"; indexOfRefraction: 2.0; metalness: 0.9 }
                DronePart { meshSource: "Djif450/DroneModel_BLDC_3/node.mesh"; baseColor: "black"; indexOfRefraction: 2.0; metalness: 0.9 }
                DronePart { meshSource: "Djif450/DroneModel_BLDC_4/node.mesh"; baseColor: "black"; indexOfRefraction: 2.0; metalness: 0.9 }

                // Frame
                DronePart { meshSource: "Djif450/DroneModel_Base_Top_1/node.mesh"; baseColor: "black"; indexOfRefraction: 2.0; metalness: 0.9 }
                DronePart { meshSource: "Djif450/DroneModel_Base_bottom_1/node.mesh"; baseColor: "gray"; indexOfRefraction: 2.0; metalness: 0.9 }

                // Propellers — counter-rotating pairs
                AnimatedPropeller { meshSource: "Djif450/DroneModel_propeller22_1/node.mesh"; pivotPoint: Qt.vector3d(343.50, 404.07, 783.00); rotationTarget: -360; flightMode: root.vehicle ? (root.vehicle.armed + root.vehicle.airborne) : 0 }
                AnimatedPropeller { meshSource: "Djif450/DroneModel_propeller22_2/node.mesh"; pivotPoint: Qt.vector3d(343.42, 404.16, 333.06); rotationTarget: -360; flightMode: root.vehicle ? (root.vehicle.armed + root.vehicle.airborne) : 0 }
                AnimatedPropeller { meshSource: "Djif450/DroneModel_propeller2_2/node.mesh"; pivotPoint: Qt.vector3d(119.51, 402.66, 557.75); rotationTarget: 360; flightMode: root.vehicle ? (root.vehicle.armed + root.vehicle.airborne) : 0 }
                AnimatedPropeller { meshSource: "Djif450/DroneModel_propeller2_7/node.mesh"; pivotPoint: Qt.vector3d(567.97, 404.00, 558.26); rotationTarget: 360; flightMode: root.vehicle ? (root.vehicle.armed + root.vehicle.airborne) : 0 }
            }
        }
    }
}
