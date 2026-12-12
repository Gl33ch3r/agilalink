import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// The enum choices of a Fact as a grid of selectable cards, each with an optional icon and a short description
ColumnLayout {
    id: root

    property string label:          fact ? fact.label : ""
    property Fact   fact
    property var    iconSources:    []  ///< Icon per enum entry, in enum order
    property var    descriptions:   []  ///< Short description per enum entry, in enum order

    readonly property real _cardMinWidth: ScreenTools.defaultFontPixelHeight * 9

    spacing: ScreenTools.defaultFontPixelHeight * 0.5

    QGCPalette { id: qgcPal; colorGroupEnabled: root.enabled }

    QGCLabel {
        text:           root.label
        color:          qgcPal.textSecondary
        font.weight:    Font.Medium
        font.pointSize: ScreenTools.smallFontPointSize
        visible:        text !== ""
    }

    GridLayout {
        id:                 cardGrid
        Layout.fillWidth:   true
        columns:            Math.max(1, Math.min(_count, Math.floor((width + columnSpacing) / (root._cardMinWidth + columnSpacing))))
        columnSpacing:      ScreenTools.defaultFontPixelWidth
        rowSpacing:         columnSpacing

        readonly property int _count: root.fact ? root.fact.enumStrings.length : 0

        Repeater {
            model: root.fact ? root.fact.enumStrings : []

            AbstractButton {
                id:                     card
                objectName:             "settingsChoice_" + root.fact.name + "_" + index
                Layout.fillWidth:       true
                Layout.preferredWidth:  root._cardMinWidth
                implicitHeight:         ScreenTools.defaultFontPixelHeight * 3.6
                hoverEnabled:           !ScreenTools.isMobile
                checked:                index === root.fact.enumIndex
                text:                   modelData

                required property int       index
                required property string    modelData

                readonly property string _icon:         index < root.iconSources.length ? root.iconSources[index] : ""
                readonly property string _description:  index < root.descriptions.length ? root.descriptions[index] : ""

                background: Rectangle {
                    radius:         ScreenTools.defaultFontPixelHeight * 0.75
                    color:          card.checked ? qgcPal.windowInset : (card.hovered ? qgcPal.windowCard : qgcPal.windowPanel)
                    border.color:   card.checked ? qgcPal.accent : qgcPal.glassBorder

                    Rectangle {
                        anchors.fill:   parent
                        radius:         parent.radius
                        color:          qgcPal.accent
                        opacity:        0.1
                        visible:        card.checked
                    }
                }

                contentItem: RowLayout {
                    spacing: ScreenTools.defaultFontPixelWidth * 1.2

                    Rectangle {
                        Layout.leftMargin:      ScreenTools.defaultFontPixelWidth * 1.2
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 2
                        Layout.preferredHeight: Layout.preferredWidth
                        radius:                 ScreenTools.defaultFontPixelHeight * 0.55
                        color:                  qgcPal.windowInset
                        gradient:               card.checked ? accentGradient : null
                        visible:                card._icon !== ""

                        AccentGradient { id: accentGradient }

                        QGCColoredImage {
                            anchors.centerIn:   parent
                            width:              parent.width * 0.52
                            height:             width
                            sourceSize.height:  height
                            source:             card._icon
                            color:              card.checked ? qgcPal.accentText : qgcPal.textPrimary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth:   true
                        Layout.leftMargin:  card._icon === "" ? ScreenTools.defaultFontPixelWidth * 1.2 : 0
                        Layout.rightMargin: ScreenTools.defaultFontPixelWidth
                        spacing:            0

                        QGCLabel {
                            Layout.fillWidth:   true
                            text:               card.text
                            font.weight:        Font.DemiBold
                            elide:              Text.ElideRight
                        }

                        QGCLabel {
                            Layout.fillWidth:   true
                            text:               card._description
                            color:              qgcPal.textTertiary
                            font.pointSize:     ScreenTools.smallFontPointSize
                            elide:              Text.ElideRight
                            visible:            text !== ""
                        }
                    }
                }

                onClicked: {
                    if (index !== root.fact.enumIndex) {
                        root.fact.enumIndex = index
                    }
                }
            }
        }
    }
}
