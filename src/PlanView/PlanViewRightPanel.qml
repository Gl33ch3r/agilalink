import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Mission tile beside the Plan view map: plan name and totals, the tabbed plan editor, then the file and vehicle
/// actions. Slides off the right edge when closed so the map can use the width.
Item {
    required property var editorMap
    required property var planMasterController

    signal editingLayerChangeRequested(int layer)
    signal toolbarButtonClicked()

    id: root

    objectName: "planView_rightPanel"

    /// Width of the open/close button which hangs off the left edge of the panel
    readonly property real toggleWidth: panelOpenCloseButton.width
    readonly property bool isOpen:      panelOpenCloseButton._expanded

    property real _toolsMargin:         ScreenTools.defaultFontPixelWidth * 0.75
    property var  _missionController:   planMasterController.missionController
    property real _controllerProgressPct: _missionController.progressPct
    readonly property real _padding:    ScreenTools.defaultFontPixelHeight * 1.125
    // The plan name and totals give way to the editor when the panel is short
    readonly property bool _showHeader: height >= ScreenTools.defaultFontPixelHeight * 40

    function _openPanel() {
        root.anchors.left = undefined
        root.anchors.right = root.parent.right
    }

    function _closePanel() {
        root.anchors.right = undefined
        root.anchors.left = root.parent.right
    }

    function _formatTime(totalSeconds) {
        if (!totalSeconds) {
            return "0:00"
        }
        const hours = Math.floor(totalSeconds / 3600)
        const minutes = Math.floor((totalSeconds % 3600) / 60)
        const seconds = String(Math.floor(totalSeconds % 60)).padStart(2, "0")
        return hours > 0 ? hours + ":" + String(minutes).padStart(2, "0") + ":" + seconds : minutes + ":" + seconds
    }

    QGCPalette { id: qgcPal }

    // Open/Close panel
    Item {
        id:                     panelOpenCloseButton
        objectName:             "planView_rightPanelToggle"
        anchors.right:          parent.left
        anchors.rightMargin:    ScreenTools.defaultFontPixelHeight * 0.75
        anchors.bottom:         parent.bottom
        anchors.bottomMargin:   root._padding
        width:                  toggleButtonRect.width
        height:                 toggleButtonRect.height

        property bool _expanded: root.anchors.right == root.parent.right

        GlassPanel {
            id:         toggleButtonRect
            width:      ScreenTools.defaultFontPixelHeight * 2.25
            height:     width
            radius:     ScreenTools.defaultFontPixelHeight * 0.625
            strong:     true

            QGCColoredImage {
                anchors.centerIn:   parent
                width:              parent.width * 0.45
                height:             width
                sourceSize.height:  height
                source:             "/qmlimages/ChevronRight.svg"
                rotation:           panelOpenCloseButton._expanded ? 0 : 180
                color:              qgcPal.textPrimary
            }
        }

        QGCMouseArea {
            anchors.fill: parent

            onClicked: {
                if (panelOpenCloseButton._expanded) {
                    root._closePanel()
                } else {
                    root._openPanel()
                }
            }
        }
    }

    Rectangle {
        id:             tile
        anchors.fill:   parent
        radius:         ScreenTools.defaultFontPixelHeight * 1.125
        color:          qgcPal.windowPanel
        border.color:   qgcPal.borderSubtle

        DeadMouseArea {
            anchors.fill:   parent
        }

        // Mission sync progress along the top edge
        Rectangle {
            x:          tile.radius
            width:      (tile.width - tile.radius * 2) * root._controllerProgressPct
            height:     ScreenTools.defaultFontPixelHeight * 0.15
            radius:     height / 2
            visible:    root._controllerProgressPct > 0 && root._controllerProgressPct < 1
            gradient:   AccentGradient { }
        }

        ColumnLayout {
            anchors.fill:       parent
            anchors.topMargin:  1
            anchors.bottomMargin: 1
            spacing:            0

            // Plan name and mission totals
            ColumnLayout {
                Layout.fillWidth:   true
                Layout.margins:     root._padding
                spacing:            ScreenTools.defaultFontPixelHeight * 0.25
                visible:            root._showHeader

                QGCLabel {
                    text:           planMasterController.dirtyForSave ? qsTr("Mission · unsaved") : qsTr("Mission")
                    color:          qgcPal.textSecondary
                    font.pointSize: ScreenTools.smallFontPointSize
                    font.weight:    Font.Medium
                }

                QGCLabel {
                    Layout.fillWidth:   true
                    text:               planMasterController.currentPlanFileName !== "" ? planMasterController.currentPlanFileName
                                                                                        : qsTr("Untitled plan")
                    font.pointSize:     ScreenTools.defaultFontPointSize * 1.2
                    font.weight:        Font.DemiBold
                    elide:              Text.ElideRight
                }

                RowLayout {
                    Layout.fillWidth:   true
                    Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.6
                    spacing:            ScreenTools.defaultFontPixelHeight * 0.5

                    StatBox {
                        label: qsTr("Distance")
                        value: QGroundControl.unitsConversion.metersToAppSettingsHorizontalDistanceUnitsString(
                                   root._missionController.missionTotalDistance)
                    }
                    StatBox {
                        label: qsTr("Duration")
                        value: root._formatTime(root._missionController.missionTime)
                    }
                    StatBox {
                        label: qsTr("Batteries")
                        value: root._missionController.batteriesRequired < 0 ? "--"
                                                                             : String(root._missionController.batteriesRequired)
                    }
                }
            }

            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: 1
                color:                  qgcPal.borderSubtle
                visible:                root._showHeader
            }

            PlanPanel {
                id:                     planPanel
                Layout.fillWidth:       true
                Layout.fillHeight:      true
                Layout.leftMargin:      1
                Layout.rightMargin:     1
                editorMap:              root.editorMap
                planMasterController:   root.planMasterController
                onEditingLayerChangeRequested: (layer) => root.editingLayerChangeRequested(layer)
            }

            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: 1
                color:                  qgcPal.borderSubtle
            }

            PlanToolBarIndicators {
                Layout.fillWidth:       true
                Layout.margins:         root._padding * 0.8
                planMasterController:   root.planMasterController
                onToolbarButtonClicked: root.toolbarButtonClicked()
            }
        }
    }

    /// Called when the user picks a mission item on the map
    function showItemInspector() {
        _openPanel()
        planPanel.showItemInspector()
    }

    function showBreachReturnPoint() {
        _openPanel()
        planPanel.showBreachReturnPoint()
    }

    function showFenceInspector() {
        _openPanel()
        planPanel.showFenceInspector()
    }

    component StatBox: Rectangle {
        property string label
        property string value

        Layout.fillWidth:       true
        Layout.preferredHeight: statColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.1
        radius:                 ScreenTools.defaultFontPixelHeight * 0.75
        color:                  qgcPal.windowCard
        border.color:           qgcPal.borderSubtle

        Column {
            id:                     statColumn
            anchors.left:           parent.left
            anchors.leftMargin:     ScreenTools.defaultFontPixelHeight * 0.75
            anchors.verticalCenter: parent.verticalCenter
            spacing:                ScreenTools.defaultFontPixelHeight * 0.15

            QGCLabel {
                text:           parent.parent.label
                color:          qgcPal.textSecondary
                font.pointSize: ScreenTools.smallFontPointSize * 0.9
            }

            QGCLabel {
                text:           parent.parent.value
                font.family:    ScreenTools.numericFontFamily
                font.weight:    Font.DemiBold
                font.pointSize: ScreenTools.defaultFontPointSize * 1.1
            }
        }
    }
}
