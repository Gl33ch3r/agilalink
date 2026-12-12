pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// The video sources playing, in the main picture or in tiles, each with its kind and state: a tap makes one the main
// picture. Below them, how the tiles are laid out, and a way to the video settings to add a source.
Popup {
    id: root

    /// The manager whose sources are listed.
    property VideoManager videoManager: QGroundControl.videoManager

    readonly property VideoSettings _settings: QGroundControl.settingsManager.videoSettings
    readonly property var _sources: {
        let sources = []
        for (let i = 0; i < root.videoManager.sources.length; i++) {
            const source = root.videoManager.sources[i]
            if (source === root.videoManager.mainSource || source.tile) {
                sources.push(source)
            }
        }
        return sources
    }

    width:          ScreenTools.defaultFontPixelHeight * 19
    padding:        ScreenTools.defaultFontPixelHeight * 0.9
    modal:          false
    focus:          true
    closePolicy:    Popup.CloseOnEscape | Popup.CloseOnPressOutside

    QGCPalette { id: qgcPal }

    background: Rectangle {
        radius:         ScreenTools.defaultFontPixelHeight * 1.1
        color:          qgcPal.windowPanel
        border.color:   qgcPal.glassBorder
    }

    contentItem: ColumnLayout {
        spacing: ScreenTools.defaultFontPixelHeight * 0.6

        RowLayout {
            Layout.fillWidth: true

            QGCLabel {
                Layout.fillWidth:   true
                text:               qsTr("Video sources")
                font.weight:        Font.DemiBold
            }

            QGCLabel {
                text:           qsTr("Tap to show as main")
                color:          qgcPal.textTertiary
                font.pointSize: ScreenTools.smallFontPointSize
            }
        }

        Repeater {
            model: root._sources

            AbstractButton {
                id: sourceRow

                required property VideoStreamController modelData

                readonly property bool _main: sourceRow.modelData === root.videoManager.mainSource
                readonly property string _state: sourceRow.modelData.noSignal ? "nosignal"
                                                 : (sourceRow.modelData.reconnecting ? "retrying"
                                                    : (sourceRow.modelData.decoding ? "live" : "waiting"))

                objectName:         "videoSourcesPanel_source"
                Layout.fillWidth:   true
                implicitHeight:     rowLayout.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.7
                hoverEnabled:       !ScreenTools.isMobile

                background: Rectangle {
                    radius:         ScreenTools.defaultFontPixelHeight * 0.6
                    color:          sourceRow._main ? qgcPal.windowInset : (sourceRow.hovered ? qgcPal.windowCard : "transparent")
                    border.color:   sourceRow._main ? qgcPal.accent : "transparent"
                }

                contentItem: RowLayout {
                    id:         rowLayout
                    spacing:    ScreenTools.defaultFontPixelWidth

                    Rectangle {
                        Layout.leftMargin:      ScreenTools.defaultFontPixelWidth * 0.6
                        Layout.preferredWidth:  kindLabel.implicitWidth + ScreenTools.defaultFontPixelHeight * 0.7
                        Layout.preferredHeight: kindLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.3
                        radius:                 height / 2
                        color:                  qgcPal.windowCard
                        border.color:           qgcPal.borderSubtle

                        QGCLabel {
                            id:                 kindLabel
                            anchors.centerIn:   parent
                            text:               sourceRow.modelData.role === VideoSourceRole.Thermal ? qsTr("Thermal")
                                                : (sourceRow.modelData.role === VideoSourceRole.Camera ? qsTr("USB")
                                                   : (sourceRow.modelData.transport.split(/[ /(]/)[0] || qsTr("Stream")))
                            font.pointSize:     ScreenTools.smallFontPointSize * 0.9
                            font.weight:        Font.DemiBold
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth:   true
                        spacing:            0

                        QGCLabel {
                            Layout.fillWidth:   true
                            text:               sourceRow.modelData.displayName
                            textFormat:         Text.PlainText
                            font.weight:        Font.DemiBold
                            elide:              Text.ElideRight
                        }

                        QGCLabel {
                            Layout.fillWidth:   true
                            text: {
                                const size = sourceRow.modelData.videoSize
                                const stats = sourceRow.modelData.stats
                                if (!sourceRow.modelData.decoding || size.height <= 0) {
                                    return sourceRow._main ? qsTr("Main picture") : qsTr("Tile")
                                }
                                return size.width + "×" + size.height + (stats.valid && stats.fps > 0 ? " · " + Math.round(stats.fps) + " fps" : "")
                            }
                            color:              qgcPal.textTertiary
                            font.family:        ScreenTools.numericFontFamily
                            font.pointSize:     ScreenTools.smallFontPointSize
                            elide:              Text.ElideRight
                        }
                    }

                    Rectangle {
                        Layout.rightMargin:     ScreenTools.defaultFontPixelWidth * 0.6
                        Layout.preferredWidth:  stateRow.implicitWidth + ScreenTools.defaultFontPixelHeight * 0.8
                        Layout.preferredHeight: stateRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.35
                        radius:                 height / 2
                        color:                  Qt.alpha(stateRow._color, 0.12)
                        border.color:           Qt.alpha(stateRow._color, 0.3)

                        Row {
                            id:                 stateRow
                            anchors.centerIn:   parent
                            spacing:            ScreenTools.defaultFontPixelWidth * 0.4

                            readonly property color _color: sourceRow._state === "live" ? qgcPal.colorGreen
                                                            : (sourceRow._state === "retrying" ? qgcPal.colorOrange : qgcPal.textSecondary)

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width:                  ScreenTools.defaultFontPixelHeight * 0.38
                                height:                 width
                                radius:                 width / 2
                                color:                  stateRow._color
                                visible:                sourceRow._state === "live" || sourceRow._state === "retrying"
                            }

                            QGCLabel {
                                text: sourceRow._state === "live" ? qsTr("Live")
                                      : (sourceRow._state === "retrying" ? qsTr("Retrying")
                                         : (sourceRow._state === "nosignal" ? qsTr("No signal") : qsTr("Waiting")))
                                color:          stateRow._color
                                font.pointSize: ScreenTools.smallFontPointSize * 0.9
                                font.weight:    Font.DemiBold
                            }
                        }
                    }
                }

                onClicked: {
                    if (!sourceRow._main) {
                        root.videoManager.selectSource(sourceRow.modelData)
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: qgcPal.borderSubtle }

        QGCLabel {
            text:           qsTr("Tile layout")
            color:          qgcPal.textSecondary
            font.pointSize: ScreenTools.smallFontPointSize
        }

        QGCSegmentedControl {
            objectNamePrefix:   "videoSourcesPanel_layout_"
            model:              [qsTr("Row"), qsTr("Column"), qsTr("Grid"), qsTr("Hidden")]
            currentIndex:       root._settings.videoTileLayout.rawValue
            onActivated:        (index) => root._settings.videoTileLayout.rawValue = index
        }

        RowLayout {
            Layout.fillWidth: true

            QGCLabel {
                Layout.fillWidth:   true
                text:               qsTr("Tile size")
            }

            QGCSegmentedControl {
                model:          [qsTr("S"), qsTr("M"), qsTr("L")]
                currentIndex:   root._settings.videoTileSize.rawValue
                onActivated:    (index) => root._settings.videoTileSize.rawValue = index
            }
        }

        QGCCheckBoxSlider {
            Layout.fillWidth:   true
            text:               qsTr("Show stats on tiles")
            checked:            root._settings.videoTileStats.rawValue
            onClicked:          root._settings.videoTileStats.rawValue = checked
        }

        QGCButton {
            Layout.fillWidth:   true
            text:               qsTr("Add or change a source…")
            onClicked: {
                root.close()
                mainWindow.showSettingsTool("Video")
            }
        }
    }
}
