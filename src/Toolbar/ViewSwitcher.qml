import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Segmented switch between the main views, shown at the right end of each view's toolbar
RowLayout {
    id:         control
    spacing:    ScreenTools.defaultFontPixelWidth / 2

    property var _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle

    QGCPalette { id: qgcPal }

    Repeater {
        model: [
            { view: "plan",    text: qsTr("Plan"),    objectName: "viewSwitcher_plan" },
            { view: "fly",     text: qsTr("Fly"),     objectName: "viewSwitcher_fly" },
            { view: "setup",   text: qsTr("Setup"),   objectName: "viewSwitcher_setup" },
            { view: "analyze", text: qsTr("Analyze"), objectName: "viewSwitcher_analyze" }
        ]

        Rectangle {
            required property var modelData

            readonly property bool _selected:   mainWindow.activeView === modelData.view
            readonly property bool _available:  modelData.view !== "setup" || !!control._activeVehicle

            objectName:             modelData.objectName
            Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2.2
            Layout.preferredWidth:  segmentLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 3
            radius:                 ScreenTools.defaultFontPixelHeight * 0.5
            color:                  _selected ? qgcPal.textPrimary : "transparent"
            opacity:                _available ? 1 : 0.4

            QGCLabel {
                id:                 segmentLabel
                anchors.centerIn:   parent
                text:               modelData.text
                font.weight:        Font.DemiBold
                color:              parent._selected ? qgcPal.windowPanel : qgcPal.textSecondary
            }

            QGCMouseArea {
                anchors.fill:   parent
                enabled:        parent._available && !parent._selected
                onClicked: {
                    if (!mainWindow.allowViewSwitch()) {
                        return
                    }
                    switch (parent.modelData.view) {
                    case "plan":    mainWindow.showPlanView(); break
                    case "fly":     mainWindow.showFlyView(); break
                    case "setup":   mainWindow.showVehicleConfig(); break
                    case "analyze": mainWindow.showAnalyzeTool(); break
                    }
                }
            }
        }
    }
}
