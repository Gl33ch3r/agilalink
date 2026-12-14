import QGroundControl
import QGroundControl.FlyView

GuidedToolStripAction {
    objectName: "flyToolStrip_pauseButton"
    // Boats, rovers and subs hold their position rather than hover
    text:       _guidedController.pauseHoldsPosition ? _guidedController.holdTitle : _guidedController.pauseTitle
    iconSource: "/res/pause-mission.svg"
    // Always in the action bar of a connected vehicle, available while it is under way
    visible:    !!QGroundControl.multiVehicleManager.activeVehicle
    enabled:    _guidedController.showPause
    actionID:   _guidedController.actionPause
}
