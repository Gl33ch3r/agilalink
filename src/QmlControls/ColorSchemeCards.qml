import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Picks the color scheme from cards that preview each scheme
ColumnLayout {
    id: root

    property string label:  fact ? fact.label : ""
    property Fact   fact:   QGroundControl.settingsManager.appSettings.indoorPalette

    // The previews show the schemes themselves, so they cannot follow the active palette. Matches QGCPalette.
    readonly property var _schemes: [
        { value: 1, detail: qsTr("Dark"),   window: "#07080b", panel: "#151821", rail: "#1c2029" },
        { value: 0, detail: qsTr("Light"),  window: "#eef0f5", panel: "#ffffff", rail: "#d9dce6" }
    ]

    spacing: ScreenTools.defaultFontPixelHeight * 0.5

    QGCPalette { id: qgcPal; colorGroupEnabled: root.enabled }

    QGCLabel {
        text:           root.label
        font.weight:    Font.Medium
        visible:        text !== ""
    }

    RowLayout {
        Layout.fillWidth:   true
        spacing:            ScreenTools.defaultFontPixelWidth

        Repeater {
            model: root._schemes

            AbstractButton {
                id:                     card
                objectName:             "settingsColorScheme_" + index
                Layout.fillWidth:       true
                Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 9
                implicitHeight:         preview.height + nameRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.2
                hoverEnabled:           !ScreenTools.isMobile
                checked:                root.fact && Number(root.fact.rawValue) === modelData.value
                text:                   root.fact ? root.fact.enumStrings[root.fact.enumValues.indexOf(modelData.value)] : ""

                required property int index
                required property var modelData

                background: Rectangle {
                    radius:         ScreenTools.defaultFontPixelHeight * 0.8
                    color:          card.hovered && !card.checked ? qgcPal.windowCard : qgcPal.windowPanel
                    border.color:   card.checked ? qgcPal.accent : qgcPal.glassBorder
                    border.width:   card.checked ? 2 : 1
                }

                contentItem: Item {
                    Rectangle {
                        id:                 preview
                        x:                  ScreenTools.defaultFontPixelHeight * 0.5
                        y:                  x
                        width:              parent.width - x * 2
                        height:             ScreenTools.defaultFontPixelHeight * 4
                        radius:             ScreenTools.defaultFontPixelHeight * 0.5
                        color:              card.modelData.window

                        readonly property real _gap: ScreenTools.defaultFontPixelHeight * 0.3

                        Rectangle {
                            x:      preview._gap
                            y:      preview._gap
                            width:  ScreenTools.defaultFontPixelHeight * 0.8
                            height: preview.height - preview._gap * 2
                            radius: preview._gap
                            color:  card.modelData.rail
                        }

                        Rectangle {
                            x:      ScreenTools.defaultFontPixelHeight * 0.8 + preview._gap * 2
                            y:      preview._gap
                            width:  preview.width - x - preview._gap
                            height: preview._gap * 1.6
                            radius: preview._gap / 2
                            color:  card.modelData.panel
                        }

                        Rectangle {
                            x:      ScreenTools.defaultFontPixelHeight * 0.8 + preview._gap * 2
                            y:      preview._gap * 3.6
                            width:  (preview.width - x - preview._gap) * 0.64
                            height: preview.height - y - preview._gap
                            radius: preview._gap
                            gradient: AccentGradient { }
                            opacity: 0.85
                        }

                        Rectangle {
                            x:      preview.width - width - preview._gap
                            y:      preview._gap * 3.6
                            width:  (preview.width - ScreenTools.defaultFontPixelHeight * 0.8 - preview._gap * 3) * 0.33
                            height: preview.height - y - preview._gap
                            radius: preview._gap
                            color:  card.modelData.panel
                        }
                    }

                    RowLayout {
                        id:                 nameRow
                        anchors.left:       preview.left
                        anchors.right:      preview.right
                        anchors.top:        preview.bottom
                        anchors.topMargin:  ScreenTools.defaultFontPixelHeight * 0.4
                        spacing:            ScreenTools.defaultFontPixelWidth * 0.6

                        QGCColoredImage {
                            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 0.85
                            Layout.preferredHeight: Layout.preferredWidth
                            sourceSize.height:      Layout.preferredHeight
                            source:                 "/qmlimages/SetCheck.svg"
                            color:                  qgcPal.accent
                            visible:                card.checked
                        }

                        QGCLabel {
                            Layout.fillWidth:   true
                            text:               card.text
                            font.weight:        Font.DemiBold
                            elide:              Text.ElideRight
                        }

                        QGCLabel {
                            text:           card.modelData.detail
                            color:          qgcPal.textTertiary
                            font.pointSize: ScreenTools.smallFontPointSize
                        }
                    }
                }

                onClicked: {
                    if (!checked) {
                        root.fact.rawValue = modelData.value
                    }
                }
            }
        }
    }
}
