import QGroundControl
import QGroundControl.FlyView

GuidedToolStripAction {
    // Boats, rovers and subs hold their position rather than hover
    text:       _surfaceOrUnderwater ? qsTr("Hold") : _guidedController.pauseTitle
    iconSource: "/res/pause-mission.svg"
    // Always in the action bar of a connected vehicle, available while it is under way
    visible:    !!QGroundControl.multiVehicleManager.activeVehicle
    enabled:    _guidedController.showPause
    actionID:   _guidedController.actionPause

    property var  _vehicle: QGroundControl.multiVehicleManager.activeVehicle
    readonly property bool _surfaceOrUnderwater: !!_vehicle && (_vehicle.rover || _vehicle.sub)
}
