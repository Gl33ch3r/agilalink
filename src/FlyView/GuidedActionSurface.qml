import QtQuick
import QtQuick.Dialogs

import QGroundControl
import QGroundControl.Controls

/// Brings a sub up to the surface, in its Surface flight mode: the sub's counterpart to Return and Land
ToolStripAction {
    objectName: "flyToolStrip_surfaceButton"
    text:       qsTr("Surface")
    iconSource: "/res/takeoff.svg"
    visible:    _surfaceMode !== ""
    enabled:    !!_vehicle && _vehicle.armed && _vehicle.flightMode !== _surfaceMode

    /// Styles the button like the other emergency actions of the Fly view action bar
    property string emphasis: "danger"

    property var _vehicle: QGroundControl.multiVehicleManager.activeVehicle
    // The vehicle's own name for the mode, as its firmware lists it
    readonly property string _surfaceMode: {
        if (!_vehicle || !_vehicle.sub) {
            return ""
        }
        const modes = _vehicle.flightModes
        for (let i = 0; i < modes.length; i++) {
            if (modes[i].toLowerCase() === "surface") {
                return modes[i]
            }
        }
        return ""
    }

    onTriggered: {
        QGroundControl.showMessageDialog(mainWindow, qsTr("Surface"),
                                         qsTr("Switch to Surface mode? The sub stops what it is doing and rises to the surface."),
                                         Dialog.Yes | Dialog.Cancel,
                                         function() { _vehicle.flightMode = _surfaceMode })
    }
}
