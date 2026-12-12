import QtQuick
import QtQuick.Controls

import QGroundControl
import QGroundControl.Controls

/// Segmented control across the top of the plan panel: one segment per tab, labelled when there is room and showing
/// icons otherwise
Item {
    id: root

    property var    model:          []  ///< Entries from PlanPanelLogic.tabModel()
    property string currentTab
    property string style:          "icon"  ///< "text" or "icon"

    signal tabClicked(string tab)

    readonly property bool _textStyle: style === "text"
    readonly property real _inset: ScreenTools.defaultFontPixelHeight * 0.2
    readonly property var _icons: ({
        "plan":     "/qmlimages/Plan.svg",
        "mission":  "/res/waypoint.svg",
        "fence":    "/res/GeoFence.svg",
        "rally":    "/res/RallyPoint.svg"
    })
    readonly property var _labels: ({
        "plan":     qsTr("Plan"),
        "mission":  qsTr("Mission"),
        "fence":    qsTr("Fence"),
        "rally":    qsTr("Rally")
    })

    implicitWidth:  pillRow.implicitWidth + _inset * 2
    implicitHeight: ScreenTools.defaultFontPixelHeight * 2.25

    QGCPalette { id: qgcPal }

    // Disabled segments and the gaps between them would otherwise pass presses through to what is underneath. All
    // buttons are accepted because right and middle drags orbit the GeoMap camera. Stealing is prevented because the
    // map's drag handlers would otherwise take the drag over once it moves. The wheel is taken too.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        preventStealing: true

        onWheel: (wheel) => wheel.accepted = true
    }

    Rectangle {
        anchors.fill:   parent
        radius:         ScreenTools.defaultFontPixelHeight * 0.625
        color:          qgcPal.windowCard
        border.color:   qgcPal.borderSubtle
    }

    Row {
        id: pillRow

        x:          root._inset
        y:          root._inset
        height:     root.height - root._inset * 2
        spacing:    root._inset

        Repeater {
            id: pillRepeater

            model: root.model

            AbstractButton {
                id: pill

                required property var modelData

                readonly property bool current: modelData.id === root.currentTab

                objectName:     "planPanel_tab_" + modelData.id
                text:           root._labels[modelData.id]
                enabled:        modelData.enabled
                width:          (root.width - root._inset * 2 - pillRow.spacing * (pillRepeater.count - 1)) / Math.max(1, pillRepeater.count)
                height:         pillRow.height
                implicitWidth:  tabContent.implicitWidth + ScreenTools.defaultFontPixelHeight
                hoverEnabled:   !ScreenTools.isMobile
                focusPolicy:    Qt.ClickFocus

                Accessible.name: text

                onClicked: root.tabClicked(modelData.id)

                QGCPalette { id: pillPal; colorGroupEnabled: pill.enabled }

                background: Rectangle {
                    radius:         ScreenTools.defaultFontPixelHeight * 0.45
                    color:          pill.current ? Qt.alpha(pillPal.accent, 0.18) : (pill.hovered ? pillPal.windowInset : "transparent")
                    border.width:   pill.current ? 1 : 0
                    border.color:   Qt.alpha(pillPal.accent, 0.5)
                }

                contentItem: Item {
                    Row {
                        id:                 tabContent
                        anchors.centerIn:   parent
                        spacing:            ScreenTools.defaultFontPixelWidth * 0.6

                        QGCColoredImage {
                            anchors.verticalCenter: parent.verticalCenter
                            width:                  ScreenTools.defaultFontPixelHeight * 0.9
                            height:                 width
                            visible:                !root._textStyle
                            source:                 root._icons[pill.modelData.id]
                            color:                  pill.current ? pillPal.textPrimary : pillPal.textSecondary
                            fillMode:               Image.PreserveAspectFit
                            sourceSize.height:      height
                        }

                        QGCLabel {
                            id:                     tabText
                            anchors.verticalCenter: parent.verticalCenter
                            visible:                root._textStyle
                            text:                   pill.text
                            color:                  pill.current ? pillPal.textPrimary : pillPal.textSecondary
                            font.weight:            pill.current ? Font.DemiBold : Font.Medium
                            font.pointSize:         ScreenTools.defaultFontPointSize * 0.95
                        }
                    }
                }

                // Warning dot at the segment's top right
                Rectangle {
                    id: badge

                    readonly property real margin: ScreenTools.defaultFontPixelHeight * 0.2

                    objectName:         "planPanel_tabBadge_" + pill.modelData.id
                    x:                  pill.width - width - margin
                    y:                  margin
                    z:                  1
                    width:              ScreenTools.defaultFontPixelHeight * 0.5
                    height:             width
                    radius:             width / 2
                    visible:            pill.modelData.warn
                    color:              pillPal.colorOrange
                }
            }
        }
    }
}
