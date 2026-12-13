import QGroundControl
import QGroundControl.FlyView

GuidedToolStripAction {
    text:       _guidedController.rtlTitle
    iconSource: "/res/rtl.svg"
    // A flight action: the Fly view dock shows it once the vehicle is armed
    visible:    !!_activeVehicle && _activeVehicle.armed && _activeVehicle.rtlFlightMode !== ""
    enabled:    _guidedController.showRTL
    actionID:   _guidedController.actionRTL
    emphasis:   "danger"

    property var _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
}
