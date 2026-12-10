import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

Item {
    required property var guidedValueSlider

    id:     control
    width:  parent.width
    height: ScreenTools.toolbarHeight + _railMargin

    property var    _activeVehicle:     QGroundControl.multiVehicleManager.activeVehicle
    property bool   _communicationLost: _activeVehicle ? _activeVehicle.vehicleLinkManager.communicationLost : false
    property real   _railMargin:        ScreenTools.defaultFontPixelHeight * 0.75
    property real   _segmentPadding:    ScreenTools.defaultFontPixelWidth * 1.75
    property var    _guidedController:  globals.guidedControllerFlyView

    function dropMainStatusIndicatorTool(showMessages = false) {
        mainStatusIndicator.dropMainStatusIndicator(showMessages);
    }

    QGCPalette { id: qgcPal }

    // Floating status rail inset from the window edges
    QGCPanel {
        id:                 rail
        anchors.fill:       parent
        anchors.leftMargin: control._railMargin
        anchors.rightMargin: control._railMargin
        anchors.topMargin:  control._railMargin
    }

    QGCFlickable {
        anchors.fill:       rail
        clip:               true
        contentWidth:       toolBarLayout.width
        flickableDirection: Flickable.HorizontalFlick

        Row {
            id:         toolBarLayout
            height:     parent.height
            spacing:    0

            RowLayout {
                id:         leftPanel
                height:     parent.height
                spacing:    0

                // Vehicle block: logo menu and overall readiness
                RowLayout {
                    id:                     mainStatusLayout
                    Layout.fillHeight:      true
                    Layout.leftMargin:      ScreenTools.defaultFontPixelWidth
                    Layout.rightMargin:     control._segmentPadding
                    spacing:                ScreenTools.defaultFontPixelWidth

                    Rectangle {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 2.4
                        Layout.preferredHeight: Layout.preferredWidth
                        radius:                 ScreenTools.defaultFontPixelHeight * 0.5
                        color:                  qgcPal.brandPrimary

                        QGCToolBarButton {
                            id:                 qgcButton
                            objectName:         "toolbar_qgcLogo"
                            anchors.centerIn:   parent
                            height:             parent.height
                            leftPadding:        0
                            rightPadding:       0
                            icon.source:        "/res/QGCLogoFull.svg"
                            logo:               true
                            onClicked:          mainWindow.showToolSelectDialog()
                        }
                    }

                    MainStatusIndicator {
                        id:                 mainStatusIndicator
                        objectName:         "toolbar_mainStatusIndicator"
                        Layout.fillHeight:  true
                    }
                }

                QGCButton {
                    id:                 disconnectButton
                    Layout.rightMargin: control._segmentPadding
                    text:               qsTr("Disconnect")
                    onClicked:          _activeVehicle.closeVehicle()
                    visible:            _activeVehicle && _communicationLost
                }

                RailDivider { visible: _activeVehicle }

                FlightModeIndicator {
                    objectName:         "toolbar_flightModeIndicator"
                    Layout.fillHeight:  true
                    Layout.leftMargin:  control._segmentPadding
                    Layout.rightMargin: control._segmentPadding
                    visible:            _activeVehicle
                }

                RailDivider { visible: _activeVehicle }

                ArmedIndicator {
                    Layout.fillHeight:  true
                    Layout.leftMargin:  control._segmentPadding
                    Layout.rightMargin: control._segmentPadding
                    visible:            _activeVehicle
                }

                FlyViewToolBarIndicators {
                    id:                 flyViewIndicators
                    Layout.fillHeight:  true
                    segmentPadding:     control._segmentPadding
                }
            }

            Item {
                id:     centerPanel
                // center panel takes up all remaining space in toolbar between left and right panels
                width:  Math.max(guidedActionConfirm.visible ? guidedActionConfirm.width : 0, rail.width - (leftPanel.width + rightPanel.width))
                height: parent.height

                GuidedActionConfirm {
                    id:                         guidedActionConfirm
                    height:                     parent.height
                    anchors.horizontalCenter:   parent.horizontalCenter
                    guidedController:           control._guidedController
                    guidedValueSlider:          control.guidedValueSlider
                    messageDisplay:             guidedActionMessageDisplay
                }
            }

            Item {
                id:     rightPanel
                width:  viewSwitcher.implicitWidth + ScreenTools.defaultFontPixelWidth * 2
                height: parent.height

                ViewSwitcher {
                    id:                     viewSwitcher
                    anchors.right:          parent.right
                    anchors.rightMargin:    ScreenTools.defaultFontPixelWidth
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    component RailDivider: Rectangle {
        Layout.fillHeight:      true
        Layout.topMargin:       ScreenTools.defaultFontPixelHeight * 0.6
        Layout.bottomMargin:    ScreenTools.defaultFontPixelHeight * 0.6
        Layout.preferredWidth:  1
        color:                  qgcPal.borderSubtle
    }

    // The guided action message display is outside of the GuidedActionConfirm control so that it doesn't end up as
    // part of the Flickable
    Rectangle {
        id:                         guidedActionMessageDisplay
        anchors.top:                control.bottom
        anchors.topMargin:          _margins
        x:                          control.mapFromItem(guidedActionConfirm.parent, guidedActionConfirm.x, 0).x + (guidedActionConfirm.width - guidedActionMessageDisplay.width) / 2
        width:                      messageLabel.contentWidth + (_margins * 2)
        height:                     messageLabel.contentHeight + (_margins * 2)
        color:                      qgcPal.windowTransparent
        radius:                     ScreenTools.defaultBorderRadius
        visible:                    guidedActionConfirm.visible

        QGCLabel {
            id:         messageLabel
            x:          _margins
            y:          _margins
            width:      ScreenTools.defaultFontPixelWidth * 30
            wrapMode:   Text.WordWrap
            text:       guidedActionConfirm.message
        }

        PropertyAnimation {
            id:         messageOpacityAnimation
            target:     guidedActionMessageDisplay
            property:   "opacity"
            from:       1
            to:         0
            duration:   500
        }

        Timer {
            id:             messageFadeTimer
            interval:       4000
            onTriggered:    messageOpacityAnimation.start()
        }
    }

    ParameterDownloadProgress {
        anchors.fill: rail
    }
}
