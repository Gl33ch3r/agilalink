import QtQuick

import QGroundControl

/// The theme's accent gradient, accent to accentAlt. Reserved for the active route, the primary action and selection.
Gradient {
    orientation: Gradient.Horizontal

    GradientStop { position: 0; color: QGroundControl.globalPalette.accent }
    GradientStop { position: 1; color: QGroundControl.globalPalette.accentAlt }
}
