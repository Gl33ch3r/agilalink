import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import QGroundControl
import QGroundControl.Controls
import QGroundControl.PlanView

Rectangle {
    id: _root

    property var planMasterController
    property string statusHint: ""

    property var _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
    property real _controllerProgressPct: planMasterController.missionController.progressPct

    signal toolbarButtonClicked()

    property real _railMargin: ScreenTools.defaultFontPixelHeight * 0.75

    width: parent.width
    height: ScreenTools.toolbarHeight + _railMargin
    color: "transparent"

    QGCPalette { id: qgcPal }

    // Floating rail inset from the window edges, like the Fly view's
    QGCPanel {
        id: rail
        anchors.fill: parent
        anchors.leftMargin: _root._railMargin
        anchors.rightMargin: _root._railMargin
        anchors.topMargin: _root._railMargin
    }

    Rectangle {
        id: logoSquare
        anchors.left: rail.left
        anchors.leftMargin: ScreenTools.defaultFontPixelWidth
        anchors.verticalCenter: rail.verticalCenter
        width: ScreenTools.defaultFontPixelHeight * 2.4
        height: width
        radius: ScreenTools.defaultFontPixelHeight * 0.5
        color: qgcPal.brandPrimary

        QGCToolBarButton {
            id: qgcButton
            objectName: "toolbar_qgcLogo"
            anchors.centerIn: parent
            height: parent.height
            leftPadding: 0
            rightPadding: 0
            icon.source: "/res/QGCLogoFull.svg"
            logo: true
            onClicked: mainWindow.showToolSelectDialog()
        }
    }

    ViewSwitcher {
        id: viewSwitcher
        anchors.right: rail.right
        anchors.rightMargin: ScreenTools.defaultFontPixelWidth
        anchors.verticalCenter: rail.verticalCenter
    }

    QGCFlickable {
        id: toolsFlickable
        anchors.left: logoSquare.right
        anchors.leftMargin: ScreenTools.defaultFontPixelWidth * 1.5
        anchors.top: rail.top
        anchors.bottom: rail.bottom
        anchors.right: viewSwitcher.left
        anchors.rightMargin: ScreenTools.defaultFontPixelWidth
        clip: true
        contentWidth: toolIndicators.width
        flickableDirection: Flickable.HorizontalFlick

        PlanToolBarIndicators {
            id: toolIndicators
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            planMasterController: _root.planMasterController
            statusHint: _root.statusHint
            onToolbarButtonClicked: _root.toolbarButtonClicked()
        }
    }

    // Small mission download progress bar
    Rectangle {
        id: progressBar
        anchors.left: rail.left
        anchors.bottom: rail.bottom
        height: 4
        width: _controllerProgressPct * rail.width
        color: qgcPal.colorGreen
        visible: false

        onVisibleChanged: {
            if (visible) {
                largeProgressBar._userHide = false
            }
        }
    }

    // Large mission download progress bar
    Rectangle {
        id: largeProgressBar

        property bool _userHide: false
        property bool _showLargeProgress: progressBar.visible && !_userHide && qgcPal.globalTheme === QGCPalette.Light

        anchors.fill: rail
        radius: rail.radius
        color: qgcPal.windowPanel
        clip: true
        visible: _showLargeProgress

        Rectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: _controllerProgressPct * parent.width
            color: qgcPal.colorGreen
        }

        QGCLabel {
            anchors.centerIn: parent
            text: qsTr("Syncing Mission")
            font.pointSize: ScreenTools.largeFontPointSize
            visible: _controllerProgressPct !== 1
        }

        QGCLabel {
            anchors.centerIn: parent
            text: qsTr("Done")
            font.pointSize: ScreenTools.largeFontPointSize
            visible: _controllerProgressPct === 1
        }

        QGCLabel {
            property real _margin: ScreenTools.defaultFontPixelWidth / 2

            anchors.margins: _margin
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            text: qsTr("Click anywhere to hide")
        }

        MouseArea {
            anchors.fill: parent
            onClicked: largeProgressBar._userHide = true
        }

        Connections {
            target: QGroundControl.multiVehicleManager
            function onActiveVehicleChanged(activeVehicle) { largeProgressBar._userHide = false }
        }
    }

    Timer {
        id: resetProgressTimer
        interval: 3000
        onTriggered: progressBar.visible = false
    }

    // Progress bar
    Connections {
        target: planMasterController.missionController

        function onProgressPctChanged(progressPct) {
            if (progressPct === 1) {
                if (_root.visible) {
                    resetProgressTimer.start()
                } else {
                    progressBar.visible = false
                }
            } else if (progressPct > 0) {
                progressBar.visible = true
            }
        }
    }
}
