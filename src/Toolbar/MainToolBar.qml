import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.Toolbar

/// Bar across the top of every view: the vehicle and where you are on the left, command search in the middle and
/// vehicle status pills on the right
Item {
    id: control

    property string viewTitle
    property bool   floating: false ///< A glass bar over a full-window view

    property var    _activeVehicle:     QGroundControl.multiVehicleManager.activeVehicle
    property bool   _communicationLost: _activeVehicle ? _activeVehicle.vehicleLinkManager.communicationLost : false
    readonly property real _pillHeight: ScreenTools.defaultFontPixelHeight * 2.25
    readonly property real _rowHeight:  ScreenTools.defaultFontPixelHeight * (floating ? 3.4 : 4.25)
    readonly property real _sideMargin: ScreenTools.defaultFontPixelHeight * (floating ? 0.5 : 1.25)
    // The vehicle pill and a collapsed search need this much room before the status pills
    readonly property real _leftMinimum: vehiclePill.width + ScreenTools.defaultFontPixelHeight * 4
    // In a narrow window the status pills take a second row rather than running off the edge
    readonly property bool _wrapStatus: _leftMinimum + statusRow.implicitWidth + _sideMargin * 2 > width

    signal commandSearchRequested()

    function dropMainStatusIndicatorTool(showMessages = false) {
        mainStatusIndicator.dropMainStatusIndicator(showMessages)
    }

    implicitHeight: _wrapStatus ? _rowHeight + _pillHeight + ScreenTools.defaultFontPixelHeight * 0.75 : _rowHeight

    QGCPalette { id: qgcPal }

    GlassPanel {
        anchors.fill:   parent
        radius:         ScreenTools.defaultFontPixelHeight * 1.125
        strong:         true
        visible:        control.floating
    }

    RowLayout {
        id:                     layout
        anchors.left:           parent.left
        anchors.right:          control._wrapStatus ? parent.right : statusRow.left
        anchors.top:            parent.top
        anchors.leftMargin:     control._sideMargin
        anchors.rightMargin:    control._wrapStatus ? control._sideMargin : ScreenTools.defaultFontPixelWidth * 1.2
        height:                 control._rowHeight
        spacing:                ScreenTools.defaultFontPixelWidth * 1.2

        // Vehicle: overall status, which opens the checklist and messages
        Rectangle {
            id:                     vehiclePill
            Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2.6
            Layout.preferredWidth:  vehicleLayout.implicitWidth + ScreenTools.defaultFontPixelHeight * 1.1
            radius:                 height / 2
            color:                  qgcPal.windowCard
            border.color:           qgcPal.borderSubtle

            RowLayout {
                id:                     vehicleLayout
                anchors.left:           parent.left
                anchors.leftMargin:     ScreenTools.defaultFontPixelHeight * 0.4
                anchors.verticalCenter: parent.verticalCenter
                spacing:                ScreenTools.defaultFontPixelWidth

                Rectangle {
                    Layout.preferredWidth:  vehiclePill.height - ScreenTools.defaultFontPixelHeight * 0.7
                    Layout.preferredHeight: Layout.preferredWidth
                    radius:                 width / 2
                    color:                  qgcPal.windowInset
                    border.color:           qgcPal.glassBorder

                    QGCColoredImage {
                        anchors.centerIn:   parent
                        width:              parent.width * 0.5
                        height:             width
                        sourceSize.height:  height
                        source:             "/qmlimages/NavFly.svg"
                        color:              qgcPal.textPrimary
                    }
                }

                MainStatusIndicator {
                    id:                 mainStatusIndicator
                    objectName:         "toolbar_mainStatusIndicator"
                }

                QGCButton {
                    text:       qsTr("Disconnect")
                    small:      true
                    onClicked:  control._activeVehicle.closeVehicle()
                    visible:    control._activeVehicle && control._communicationLost
                }
            }

            ParameterDownloadProgress {
                anchors.fill: parent
            }
        }

        QGCLabel {
            objectName:     "toolbar_viewTitle"
            text:           "/ " + control.viewTitle
            color:          qgcPal.textTertiary
            font.weight:    Font.Medium
            elide:          Text.ElideRight
            Layout.maximumWidth: ScreenTools.defaultFontPixelWidth * 22
            visible:        !control._wrapStatus
        }

        // Command search, centred in the free space
        Item {
            Layout.fillWidth:       true
            Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2.5
            Layout.minimumWidth:    ScreenTools.defaultFontPixelHeight * 2.5

            Rectangle {
                id:                 searchField
                objectName:         "toolbar_commandSearch"
                anchors.centerIn:   parent
                width:              Math.min(parent.width, ScreenTools.defaultFontPixelHeight * 27.5)
                height:             parent.height
                radius:             ScreenTools.defaultFontPixelHeight * 0.75
                color:              searchMouseArea.containsMouse ? qgcPal.windowCard : qgcPal.windowPanel
                border.color:       qgcPal.borderSubtle
                Accessible.role:    Accessible.Button
                Accessible.name:    qsTr("Search or run a command")

                RowLayout {
                    anchors.fill:           parent
                    anchors.leftMargin:     ScreenTools.defaultFontPixelHeight * 0.75
                    anchors.rightMargin:    ScreenTools.defaultFontPixelHeight * 0.5
                    spacing:                ScreenTools.defaultFontPixelWidth

                    QGCColoredImage {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight
                        Layout.preferredHeight: Layout.preferredWidth
                        sourceSize.height:      Layout.preferredHeight
                        source:                 "/qmlimages/Search.svg"
                        color:                  qgcPal.textTertiary
                    }

                    QGCLabel {
                        Layout.fillWidth:   true
                        text:               qsTr("Search or run a command")
                        color:              qgcPal.textTertiary
                        elide:              Text.ElideRight
                        visible:            searchField.width > ScreenTools.defaultFontPixelHeight * 8
                    }

                    KeyCap {
                        text:       qsTr("Ctrl K")
                        visible:    searchField.width > ScreenTools.defaultFontPixelHeight * 12
                    }
                }

                QGCMouseArea {
                    id:             searchMouseArea
                    anchors.fill:   parent
                    hoverEnabled:   true
                    onClicked:      control.commandSearchRequested()
                }
            }
        }
    }

    // Flight mode, arming state and the vehicle's status pills
    RowLayout {
        id:                     statusRow
        anchors.right:          parent.right
        anchors.rightMargin:    control._sideMargin
        y:                      control._wrapStatus ? control._rowHeight - ScreenTools.defaultFontPixelHeight * 0.5
                                                    : (control._rowHeight - height) / 2
        height:                 control._pillHeight
        spacing:                ScreenTools.defaultFontPixelWidth * 1.2

        // Flight mode
        Rectangle {
            Layout.preferredHeight: control._pillHeight
            Layout.preferredWidth:  modeLayout.implicitWidth + ScreenTools.defaultFontPixelHeight * 1.5
            radius:                 height / 2
            color:                  qgcPal.windowPanel
            border.color:           qgcPal.borderSubtle
            visible:                !!control._activeVehicle

            RowLayout {
                id:                 modeLayout
                anchors.centerIn:   parent
                spacing:            ScreenTools.defaultFontPixelWidth * 0.6

                FlightModeIndicator {
                    objectName:             "toolbar_flightModeIndicator"
                    Layout.preferredHeight: control._pillHeight
                }
            }
        }

        ArmedIndicator {
            Layout.preferredHeight: control._pillHeight
            visible:                !!control._activeVehicle
        }

        FlyViewToolBarIndicators {
            id:                     flyViewIndicators
            Layout.preferredHeight: control._pillHeight
            pillHeight:             control._pillHeight
        }
    }
}
