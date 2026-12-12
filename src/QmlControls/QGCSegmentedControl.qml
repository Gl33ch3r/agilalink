import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// A row of mutually exclusive options in a single rounded track, for choices short enough to show all at once
Rectangle {
    id: control

    property var    model:          []      ///< Option labels
    property int    currentIndex:   -1
    property string objectNamePrefix        ///< Each option is named objectNamePrefix + index when set

    signal activated(int index)

    readonly property real _inset: 3

    implicitWidth:  optionRow.implicitWidth + _inset * 2
    implicitHeight: ScreenTools.defaultFontPixelHeight * 2.1
    radius:         ScreenTools.defaultFontPixelHeight * 0.6
    color:          qgcPal.windowCard
    border.color:   qgcPal.borderSubtle

    QGCPalette { id: qgcPal; colorGroupEnabled: control.enabled }

    Row {
        id:                 optionRow
        x:                  control._inset
        anchors.verticalCenter: parent.verticalCenter
        spacing:            2

        Repeater {
            model: control.model

            AbstractButton {
                id:             option
                objectName:     control.objectNamePrefix !== "" ? control.objectNamePrefix + index : ""
                implicitWidth:  Math.max(optionLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 2.4,
                                         ScreenTools.defaultFontPixelHeight * 2.2)
                implicitHeight: control.height - control._inset * 2
                hoverEnabled:   !ScreenTools.isMobile
                checked:        index === control.currentIndex
                text:           modelData

                required property int   index
                required property var   modelData

                background: Rectangle {
                    radius:         control.radius - control._inset
                    color:          option.checked ? qgcPal.windowInset : (option.hovered ? qgcPal.windowPanel : "transparent")
                    border.color:   option.checked ? qgcPal.glassBorder : "transparent"
                }

                contentItem: QGCLabel {
                    id:                     optionLabel
                    text:                   option.text
                    horizontalAlignment:    Text.AlignHCenter
                    verticalAlignment:      Text.AlignVCenter
                    font.weight:            Font.DemiBold
                    font.pointSize:         ScreenTools.defaultFontPointSize * 0.92
                    color:                  option.checked ? qgcPal.textPrimary : qgcPal.textSecondary
                }

                onClicked: {
                    if (index !== control.currentIndex) {
                        control.activated(index)
                    }
                }
            }
        }
    }
}
