import QGroundControl
import QGroundControl.Controls

SettingsButton {
    icon.color:     setupComplete ? textColor : "red"
    statusColor:    showStatus ? (setupComplete ? QGroundControl.globalPalette.colorGreen : QGroundControl.globalPalette.colorOrange)
                               : "transparent"

    property bool setupComplete: true
    property bool showStatus:    false  ///< Shows a done/to do dot, for components that require setup
}
