import QGroundControl
import QGroundControl.FlyView

GuidedToolStripAction {
    text:       _guidedController.rtlTitle
    iconSource: "/res/rtl.svg"
    // Always in the action bar of a vehicle that can return, available once it is armed
    visible:    !!_activeVehicle && _activeVehicle.rtlFlightMode !== ""
    enabled:    _guidedController.showRTL
    actionID:   _guidedController.actionRTL
    emphasis:   "danger"

    property var _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
}
