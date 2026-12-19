import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

Rectangle {
    id:                     _summaryRoot
    anchors.fill:           parent
    anchors.rightMargin:    ScreenTools.defaultFontPixelWidth
    anchors.leftMargin:     ScreenTools.defaultFontPixelWidth
    color:                  "transparent"

    signal componentRequested(var vehicleComponent)

    readonly property var   _vehicle:               QGroundControl.multiVehicleManager.activeVehicle
    readonly property var   _components:            _vehicle ? _vehicle.autopilotPlugin.vehicleComponents : []
    // Components are listed in the order recommended for setting up a vehicle
    readonly property var   _requiredComponents:    _components.filter(vehicleComponent => vehicleComponent.requiresSetup).sort((a, b) => a.setupOrder - b.setupOrder)
    readonly property int   _readyCount:            _requiredComponents.filter(vehicleComponent => vehicleComponent.setupComplete).length
    readonly property int   _remainingCount:        _requiredComponents.length - _readyCount
    readonly property var   _nextComponent:         _findNextComponent()
    readonly property real  _minCardWidth:          ScreenTools.isTinyScreen ? ScreenTools.defaultFontPixelWidth * 28 : ScreenTools.defaultFontPixelWidth * 36
    readonly property real  _spacing:               ScreenTools.defaultFontPixelHeight * 0.75
    readonly property real  _tileRadius:            ScreenTools.defaultFontPixelHeight * 1.125
    readonly property real  _minComponentCardWidth: ScreenTools.defaultFontPixelHeight * 14
    // On a narrow page the hero and the component cards shrink so the current settings stay in view
    readonly property bool  _compact:               _panelContentWidth < ScreenTools.defaultFontPixelHeight * 50
    // Column counts come from the page width rather than the grid's own, which a grid cannot size itself from
    readonly property real  _panelContentWidth:     width - _spacing * 2

    function _findNextComponent() {
        for (let i = 0; i < _requiredComponents.length; i++) {
            const vehicleComponent = _requiredComponents[i]
            if (!vehicleComponent.setupComplete && vehicleComponent.setupSource.toString() !== "") {
                return vehicleComponent
            }
        }
        return null
    }

    QGCPalette {
        id:                 qgcPal
        colorGroupEnabled:  enabled
    }

    QGCFlickable {
        anchors.fill:       parent
        contentHeight:      summaryColumn.height
        contentWidth:       _summaryRoot.width
        flickableDirection: Flickable.VerticalFlick

        ColumnLayout {
            id:         summaryColumn
            width:      _summaryRoot.width
            spacing:    _summaryRoot._spacing

            // Vehicle and how much of its required setup is done
            Rectangle {
                Layout.fillWidth:   true
                implicitHeight:     heroLayout.implicitHeight + ScreenTools.defaultFontPixelHeight * (_summaryRoot._compact ? 1.25 : 2.75)
                radius:             _summaryRoot._tileRadius
                color:              qgcPal.windowPanel
                border.color:       qgcPal.borderSubtle

                RowLayout {
                    id:                     heroLayout
                    anchors.left:           parent.left
                    anchors.right:          parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin:     ScreenTools.defaultFontPixelHeight * 1.5
                    anchors.rightMargin:    ScreenTools.defaultFontPixelHeight * 1.5
                    spacing:                ScreenTools.defaultFontPixelHeight * 1.5

                    Rectangle {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 7.5
                        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 5
                        visible:                !_summaryRoot._compact
                        radius:                 ScreenTools.defaultFontPixelHeight * 0.875
                        color:                  qgcPal.windowCard
                        border.color:           qgcPal.borderSubtle
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.alpha(qgcPal.accent, 0.28) }
                            GradientStop { position: 1; color: qgcPal.windowCard }
                        }

                        QGCColoredImage {
                            anchors.centerIn:   parent
                            width:              parent.height * 0.62
                            height:             width
                            sourceSize.height:  height
                            source:             "/qmlimages/Quad.svg"
                            color:              Qt.lighter(qgcPal.accent, 1.45)
                            fillMode:           Image.PreserveAspectFit
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth:   true
                        spacing:            ScreenTools.defaultFontPixelHeight * 0.25

                        QGCLabel {
                            Layout.fillWidth:   true
                            text:               _summaryRoot._vehicle ? qsTr("%1 %2").arg(_summaryRoot._vehicle.firmwareTypeString)
                                                                                     .arg(_summaryRoot._vehicle.vehicleTypeString)
                                                                      : qsTr("No vehicle")
                            font.pointSize:     ScreenTools.defaultFontPointSize * 1.7
                            font.weight:        Font.Bold
                            elide:              Text.ElideRight
                        }

                        QGCLabel {
                            Layout.fillWidth:   true
                            text:               _summaryRoot._vehicle && _summaryRoot._vehicle.firmwareMajorVersion >= 0
                                                ? qsTr("Firmware %1.%2.%3 %4").arg(_summaryRoot._vehicle.firmwareMajorVersion)
                                                                               .arg(_summaryRoot._vehicle.firmwareMinorVersion)
                                                                               .arg(_summaryRoot._vehicle.firmwarePatchVersion)
                                                                               .arg(_summaryRoot._vehicle.firmwareVersionTypeString)
                                                : ""
                            color:              qgcPal.textSecondary
                            elide:              Text.ElideRight
                        }
                    }

                    ColumnLayout {
                        Layout.alignment:   Qt.AlignVCenter
                        spacing:            ScreenTools.defaultFontPixelHeight * 0.35
                        visible:            _summaryRoot._requiredComponents.length > 0

                        QGCLabel {
                            Layout.alignment:   Qt.AlignRight
                            text:               _summaryRoot._remainingCount > 0 ? qsTr("Required setup") : qsTr("Ready to fly")
                            color:              qgcPal.textSecondary
                            font.pointSize:     ScreenTools.smallFontPointSize
                            font.weight:        Font.DemiBold
                        }

                        QGCLabel {
                            Layout.alignment:   Qt.AlignRight
                            text:               qsTr("%1 / %2").arg(_summaryRoot._readyCount).arg(_summaryRoot._requiredComponents.length)
                            font.family:        ScreenTools.numericFontFamily
                            font.weight:        Font.DemiBold
                            font.pointSize:     ScreenTools.defaultFontPointSize * 2
                        }

                        Rectangle {
                            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 16
                            Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 0.5
                            radius:                 height / 2
                            color:                  qgcPal.windowInset

                            Rectangle {
                                width:      parent.width * _summaryRoot._readyCount / Math.max(1, _summaryRoot._requiredComponents.length)
                                height:     parent.height
                                radius:     height / 2
                                gradient:   AccentGradient { }
                            }
                        }

                        QGCButton {
                            objectName:         "vehicleSummary_continueSetup"
                            Layout.alignment:   Qt.AlignRight
                            Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.4
                            primary:            true
                            text:               _summaryRoot._nextComponent ? qsTr("Continue setup: %1").arg(_summaryRoot._nextComponent.name) : ""
                            visible:            _summaryRoot._nextComponent !== null
                            onClicked:          _summaryRoot.componentRequested(_summaryRoot._nextComponent)
                        }
                    }
                }
            }

            // One card per component that needs setup, in setup order
            GridLayout {
                Layout.fillWidth:   true
                columns:            Math.max(1, Math.min(4, Math.floor((_summaryRoot._panelContentWidth + _summaryRoot._spacing) /
                                                                       (_summaryRoot._minComponentCardWidth + _summaryRoot._spacing))))
                columnSpacing:      _summaryRoot._spacing
                rowSpacing:         _summaryRoot._spacing
                visible:            _summaryRoot._requiredComponents.length > 0

                Repeater {
                    model: _summaryRoot._requiredComponents

                    VehicleSummaryTile {
                        objectName:         "vehicleSummary_tile_" + modelData.name
                        Layout.fillHeight:  true
                        Layout.preferredWidth: _summaryRoot._minComponentCardWidth
                        text:               modelData.name
                        step:               index + 1
                        description:        modelData.description
                        iconSource:         modelData.iconResource
                        done:               modelData.setupComplete
                        next:               modelData === _summaryRoot._nextComponent
                        clickable:          modelData.setupSource.toString() !== ""
                        compact:            _summaryRoot._compact
                        onClicked:          _summaryRoot.componentRequested(modelData)

                        required property var modelData
                        required property int index
                    }
                }
            }

            Rectangle {
                Layout.fillWidth:   true
                implicitHeight:     settingsLayout.implicitHeight + _summaryRoot._spacing * 2
                color:              qgcPal.windowPanel
                border.color:       qgcPal.borderSubtle
                radius:             _summaryRoot._tileRadius

                ColumnLayout {
                    id:                 settingsLayout
                    anchors.fill:       parent
                    anchors.margins:    _summaryRoot._spacing
                    spacing:            _summaryRoot._spacing

                    VehicleSummaryHeader {
                        text: qsTr("Current settings")
                    }

                    VehicleSummaryMasonry {
                        Layout.fillWidth:   true
                        minColumnWidth:     _summaryRoot._minCardWidth
                        spacing:            _summaryRoot._spacing
                        model:              _summaryRoot._components

                        delegate: VehicleSummaryCard {
                            vehicleComponent:   modelData
                            visible:            hasContent
                            onClicked:          _summaryRoot.componentRequested(modelData)

                            required property var modelData
                        }
                    }
                }
            }
        }
    }
}
