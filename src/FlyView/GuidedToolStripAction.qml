import QGroundControl
import QGroundControl.Controls

ToolStripAction {
    property int    actionID
    property string message
    /// "primary" or "danger" styles the action's segment in the Fly view action bar
    property string emphasis

    property var _guidedController: globals.guidedControllerFlyView

    onTriggered: {
        _guidedController.closeAll()
        _guidedController.confirmAction(actionID)
    }
}
