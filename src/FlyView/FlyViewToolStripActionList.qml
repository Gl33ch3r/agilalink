import QtQml.Models

import QGroundControl
import QGroundControl.Controls
import QGroundControl.Viewer3D

ToolStripActionList {
    id: _root

    model: [
        Viewer3DShowAction { },
        GuidedActionPause { },
        FlyViewAdditionalActionsButton { },
        GuidedActionRTL { },
        GuidedActionSurface { },
        GuidedActionTakeoff { },
        GuidedActionLand { },
        FlyViewGripperButton { }
    ]
}
