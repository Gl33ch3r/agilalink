pragma Singleton

import QtQuick

import QGroundControl

/// The vehicle type keys the preflight checklist, its custom checks and the weather check share
QtObject {
    readonly property var kinds: ["multiRotor", "vtol", "boat", "rover", "sub", "fixedWing", "other"]

    function of(vehicle) {
        if (!vehicle) {
            return "other"
        }
        if (vehicle.multiRotor) {
            return "multiRotor"
        }
        if (vehicle.vtol) {
            return "vtol"
        }
        // Boats report as rovers too
        if (vehicle.boat) {
            return "boat"
        }
        if (vehicle.rover) {
            return "rover"
        }
        if (vehicle.sub) {
            return "sub"
        }
        if (vehicle.fixedWing) {
            return "fixedWing"
        }
        return "other"
    }

    function label(kind) {
        switch (kind) {
        case "multiRotor":  return qsTr("Multirotors")
        case "vtol":        return qsTr("VTOL")
        case "boat":        return qsTr("Boats")
        case "rover":       return qsTr("Rovers")
        case "sub":         return qsTr("Subs")
        case "fixedWing":   return qsTr("Fixed wing")
        }
        return qsTr("Other vehicles")
    }

    /// Where the vehicle is: its position, else its home, else the map's place
    function place(vehicle) {
        if (vehicle && vehicle.coordinate.isValid) {
            return vehicle.coordinate
        }
        if (vehicle && vehicle.homePosition.isValid) {
            return vehicle.homePosition
        }
        return QGroundControl.flightMapPosition
    }
}
