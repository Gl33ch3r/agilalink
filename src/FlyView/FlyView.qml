import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

import QtPositioning
import QtQuick.Window
import QtQml.Models

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView
import QGroundControl.FlightMap
import QGroundControl.Toolbar
import QGroundControl.VideoManager
import QGroundControl.Viewer3D

Item {
    id: _root

    readonly property bool _is3DMode:       QGCViewer3DManager.displayMode === QGCViewer3DManager.View3D
    readonly property bool _keepSceneAlive: QGroundControl.settingsManager.viewer3DSettings.keepSceneAlive.rawValue

    // These should only be used by MainRootWindow
    property var planController:    _planController
    property var guidedController:  _guidedController

    QGCPalette { id: qgcPal }

    PlanMasterController {
        id:                     _planController
        flyView:                true
        Component.onCompleted:  start()
    }

    property bool   _mainWindowIsMap:       _mapControl ? _mapControl.pipState.state === _mapControl.pipState.fullState : true
    property bool   _isFullWindowItemDark:  _mainWindowIsMap ? (_mapControl ? _mapControl.isSatelliteMap : true) : true
    property var    _activeVehicle:         QGroundControl.multiVehicleManager.activeVehicle
    property var    _missionController:     _planController.missionController
    property var    _geoFenceController:    _planController.geoFenceController
    property var    _rallyPointController:  _planController.rallyPointController
    property real   _margins:               ScreenTools.defaultFontPixelWidth / 2
    property var    _guidedController:      guidedActionsController
    property var    _guidedValueSlider:     guidedValueSlider
    property var    _widgetLayer:           widgetLayer
    property real   _toolsMargin:           ScreenTools.defaultFontPixelWidth * 0.75
    property real   _rightPanelWidth:       ScreenTools.defaultFontPixelWidth * 30
    property var    _mapControl:            mapEngineLoader.item
    property real   _widgetMargin:          ScreenTools.defaultFontPixelWidth * 0.75
    property var    _layerOccluders:        widgetLayer.occluders
    property var    _mapOccluders:          _layerOccluders.all.concat(customOverlay.customOccluders).map(r => Qt.rect(r.x + widgetLayer.x, r.y + widgetLayer.y, r.width, r.height))

    property real   _fullItemZorder:    0
    property real   _pipItemZorder:     QGroundControl.zOrderWidgets

    readonly property bool _fullScreen: QGroundControl.videoManager.fullScreen

    /// Where the window's floating rail and top bar end; the overlays keep clear of them
    property real chromeLeftInset:  0
    property real chromeTopInset:   0
    property real chromeGap:        ScreenTools.defaultFontPixelHeight * 0.875

    // Telemetry floating over the right of the map
    FlyViewOverlayStack {
        id:                 overlayStack
        objectName:         "flyViewOverlayStack"
        anchors.top:        parent.top
        anchors.right:      parent.right
        anchors.topMargin:  chromeTopInset + chromeGap
        anchors.rightMargin: chromeGap
        missionController:  _missionController
        noFlyZones:         _mapControl && _mapControl.geoMap ? _mapControl.geoMap.noFlyZones : null
        // Gives the right edge to the guided value slider while it is open
        visible:            !_fullScreen && !guidedValueSlider.visible
        z:                  QGroundControl.zOrderWidgets
    }

    // Start card while no vehicle is connected
    OperateWelcome {
        id:                 welcomeCard
        objectName:         "operateWelcome"
        x:                  chromeLeftInset + (parent.width - chromeLeftInset - width) / 2
        y:                  chromeTopInset + (parent.height - chromeTopInset - height) / 2
        width:              implicitWidth
        height:             implicitHeight
        dismissed:          QGroundControl.runningUnitTests
        visible:            !_activeVehicle && !dismissed && !_fullScreen
        z:                  QGroundControl.zOrderWidgets + 1
    }

    // The map (or video) fills the view, under the floating chrome and overlays
    Item {
        id:                 mapHolder
        anchors.fill:       parent
        clip:               true

        // The loaded item is positioned/reparented by its PipState, not the Loader.
        Loader {
            id: mapEngineLoader
            Component.onCompleted: sourceComponent = geoMapEngineComponent
        }

        Component {
            id: geoMapEngineComponent

            FlyViewGeoMapAdapter {
                objectName:             "flyViewGeoMapAdapter"
                planMasterController:   _planController
                rightPanelWidth:        ScreenTools.defaultFontPixelHeight * 9
                pipView:                _pipView
                pipMode:                !_mainWindowIsMap
                viewportRect:           Qt.rect(widgetLayer.x, widgetLayer.y, widgetLayer.width, widgetLayer.height)
                occluders:              _mapOccluders
                chromeTopMargin:        widgetLayer.y + _layerOccluders.topRight.y + _layerOccluders.topRight.height + _widgetMargin
                chromeBottomMargin:     mapHolder.height - widgetLayer.y - Math.min(_layerOccluders.pipView.y, _layerOccluders.virtualJoystickLeft.y) + ScreenTools.defaultFontPixelWidth / 2
                mapName:                "FlightDisplayView"
                enabled:                !_is3DMode
                visible:                !_is3DMode
            }
        }

        FlyViewVideo {
            id:             videoControl
            pipView:        _pipView
            topInset:       0
            rightInset:     mapHolder.width - (widgetLayer.x + _layerOccluders.topRight.x)
            pipTilesShown:  pipTiles.shown
        }

        // Darken the top, bottom and right edges of the map so the floating glass stays legible
        Rectangle {
            anchors.left:   parent.left
            anchors.right:  parent.right
            anchors.top:    parent.top
            height:         parent.height * 0.22
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(qgcPal.window, 0.55) }
                GradientStop { position: 1; color: Qt.alpha(qgcPal.window, 0) }
            }
        }

        Rectangle {
            anchors.top:    parent.top
            anchors.bottom: parent.bottom
            anchors.right:  parent.right
            width:          parent.width * 0.28
            visible:        overlayStack.visible
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(qgcPal.window, 0) }
                GradientStop { position: 1; color: Qt.alpha(qgcPal.window, 0.45) }
            }
        }

        Rectangle {
            anchors.left:   parent.left
            anchors.right:  parent.right
            anchors.bottom: parent.bottom
            height:         parent.height * 0.3
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(qgcPal.window, 0) }
                GradientStop { position: 1; color: Qt.alpha(qgcPal.window, 0.75) }
            }
        }

        PipView {
            id:                     _pipView
            objectName:             "flyViewPipView"
            anchors.left:           parent.left
            anchors.bottom:         parent.bottom
            anchors.leftMargin:     chromeLeftInset + chromeGap
            anchors.bottomMargin:   chromeGap
            item1IsFullSettingsKey: "MainFlyWindowIsMap"
            item1:                  _mapControl
            item2:                  QGroundControl.videoManager.hasVideo ? videoControl : null
            show:                   QGroundControl.videoManager.hasVideo && !QGroundControl.videoManager.fullScreen &&
                                        (videoControl.pipState.state === videoControl.pipState.pipState ||
                                         (_mapControl && _mapControl.pipState.state === _mapControl.pipState.pipState))
            z:                      QGroundControl.zOrderWidgets
        }

        // While the map is the main view, the other video sources' tiles sit in a row above the video's
        // picture-in-picture. A column or grid layout is for the full-size video; hidden tiles stay hidden here too.
        VideoTiles {
            id:                     pipTiles
            objectName:             "flyViewPipTiles"
            anchors.left:           _pipView.left
            anchors.bottom:         _pipView.top
            anchors.leftMargin:     _pipView.occupiedRect.x
            anchors.bottomMargin:   _toolsMargin
            maximumWidth:           mapHolder.width * 0.5
            maximumHeight:          mapHolder.height * 0.25
            layout:                 QGroundControl.settingsManager.videoSettings.videoTileLayout.rawValue === VideoSettings.TileLayoutHidden
                                        ? VideoSettings.TileLayoutHidden : VideoSettings.TileLayoutRow
            // Not while the picture-in-picture is collapsed to its button
            shown:                  _pipView.visible && videoControl.pipState.state === videoControl.pipState.pipState
                                        && !QGroundControl.videoManager.fullScreen
                                        && _pipView.occupiedRect.height > ScreenTools.defaultFontPixelHeight * 3
            z:                      QGroundControl.zOrderWidgets
        }

        // Beside the tiles, or above the picture-in-picture where there are none: the video sources and how the
        // tiles are laid out
        AbstractButton {
            id:                     videoSourcesButton
            objectName:             "flyViewVideoSourcesButton"
            anchors.left:           pipTiles.visible && pipTiles.width > 0 ? pipTiles.right : _pipView.left
            anchors.bottom:         _pipView.top
            anchors.leftMargin:     pipTiles.visible && pipTiles.width > 0 ? pipTiles.spacing : _pipView.occupiedRect.x
            anchors.bottomMargin:   _toolsMargin
            width:                  ScreenTools.defaultFontPixelHeight * 6.5
            height:                 pipTiles.visible && pipTiles.height > 0 ? pipTiles.height : ScreenTools.defaultFontPixelHeight * 2.4
            hoverEnabled:           !ScreenTools.isMobile
            visible:                _pipView.visible && videoControl.pipState.state === videoControl.pipState.pipState
                                        && !QGroundControl.videoManager.fullScreen
                                        && _pipView.occupiedRect.height > ScreenTools.defaultFontPixelHeight * 3
            z:                      QGroundControl.zOrderWidgets

            background: Canvas {
                id:                 sourcesOutline
                onWidthChanged:     requestPaint()
                onHeightChanged:    requestPaint()
                // A paint asked for before the canvas is ready is dropped
                onAvailableChanged: if (available) requestPaint()

                Connections {
                    target: videoSourcesButton
                    function onHoveredChanged() { sourcesOutline.requestPaint() }
                }

                onPaint: {
                    const ctx = getContext("2d")
                    const radius = ScreenTools.defaultFontPixelHeight * 0.8
                    ctx.reset()
                    if (width < radius * 2 || height < radius * 2) {
                        return
                    }
                    ctx.fillStyle = "rgba(10, 12, 18, 0.55)"
                    ctx.strokeStyle = videoSourcesButton.hovered ? qgcPal.accent.toString() : "rgba(255, 255, 255, 0.35)"
                    ctx.lineWidth = 1.5
                    ctx.setLineDash([4, 4])
                    ctx.beginPath()
                    ctx.roundedRect(1, 1, width - 2, height - 2, radius, radius)
                    ctx.fill()
                    ctx.stroke()
                }
            }

            contentItem: Column {
                spacing: ScreenTools.defaultFontPixelHeight * 0.2

                Item { width: 1; height: Math.max(0, (videoSourcesButton.availableHeight - sourcesIcon.height - sourcesLabel.height) / 2 - 1) }

                QGCColoredImage {
                    id:                         sourcesIcon
                    anchors.horizontalCenter:   parent.horizontalCenter
                    width:                      ScreenTools.defaultFontPixelHeight
                    height:                     width
                    sourceSize.height:          height
                    source:                     "/qmlimages/VideoStream.svg"
                    color:                      "white"
                    visible:                    videoSourcesButton.height > ScreenTools.defaultFontPixelHeight * 3
                }

                QGCLabel {
                    id:                         sourcesLabel
                    anchors.horizontalCenter:   parent.horizontalCenter
                    text:                       qsTr("Video sources")
                    color:                      "white"
                    font.pointSize:             ScreenTools.smallFontPointSize
                    font.weight:                Font.DemiBold
                }
            }

            onClicked: {
                const corner = videoSourcesButton.mapToItem(mapHolder, 0, 0)
                flyVideoSourcesPanel.x = corner.x
                flyVideoSourcesPanel.y = Math.max(0, corner.y - flyVideoSourcesPanel.implicitHeight - _toolsMargin)
                flyVideoSourcesPanel.open()
            }
        }

        VideoSourcesPanel {
            id:             flyVideoSourcesPanel
            objectName:     "flyViewVideoSourcesPanel"
        }

        FlyViewWidgetLayer {
            id:                     widgetLayer
            objectName:             "flyViewWidgetLayer"
            anchors.top:            parent.top
            anchors.bottom:         parent.bottom
            anchors.left:           parent.left
            anchors.right:          guidedValueSlider.visible ? guidedValueSlider.left : parent.right
            anchors.leftMargin:     chromeLeftInset + chromeGap
            anchors.topMargin:      chromeTopInset + chromeGap
            anchors.bottomMargin:   chromeGap
            // The map controls sit beside the stack, clear of its fold handle
            anchors.rightMargin:    guidedValueSlider.visible || !overlayStack.visible ? chromeGap
                                                                                        : overlayStack.width + chromeGap * 2
                                                                                          + ScreenTools.defaultFontPixelHeight * 1.9
            z:                      _fullItemZorder + 2
            pipViewRect:            _pipView.visible ? Qt.rect(_pipView.x + _pipView.occupiedRect.x - x, _pipView.y + _pipView.occupiedRect.y - y, _pipView.occupiedRect.width, _pipView.occupiedRect.height) : Qt.rect(0, height, 0, 0)
            mapControl:             _mapControl
            dockCenterX:            mapHolder.width / 2 - x
            viewer3DCameraController: viewer3DLoader.item ? viewer3DLoader.item.cameraController : null
            visible:                !QGroundControl.videoManager.fullScreen
        }

        FlyViewCustomLayer {
            id:                 customOverlay
            anchors.fill:       widgetLayer
            z:                  _fullItemZorder + 2
            occluders:          _layerOccluders
            mapControl:         _mapControl
            visible:            !QGroundControl.videoManager.fullScreen
        }

        // Development tool for visualizing the occluders, show if needed
        FlyViewOccluderViewer {
            id:                     occluderViewer
            anchors.fill:           widgetLayer
            z:                      widgetLayer.z + 1
            occluders:              _layerOccluders
            customOccluders:        customOverlay.customOccluders
            visible:                false
        }

        GuidedActionsController {
            id:                 guidedActionsController
            missionController:  _missionController
            guidedValueSlider:     _guidedValueSlider
        }

        //-- Guided value slider (e.g. altitude)
        GuidedValueSlider {
            id:                 guidedValueSlider
            objectName:         "guidedValueSlider"
            anchors.right:      parent.right
            anchors.top:        parent.top
            anchors.bottom:     parent.bottom
            z:                  QGroundControl.zOrderTopMost
            visible:            false
        }

        Loader {
            id:           viewer3DLoader
            z:            1
            anchors.fill: parent
            visible:      _is3DMode
        }

        Binding {
            target:     viewer3DLoader.item
            property:   "topInset"
            value:      chromeTopInset
            when:       !!viewer3DLoader.item
        }

        Binding {
            target:     viewer3DLoader.item
            property:   "leftInset"
            value:      chromeLeftInset
            when:       !!viewer3DLoader.item
        }

        Connections {
            target: QGCViewer3DManager
            function onDisplayModeChanged() {
                if (QGCViewer3DManager.displayMode === QGCViewer3DManager.View3D) {
                    if (!viewer3DLoader.item) {
                        viewer3DLoader.setSource("qrc:/qml/QGroundControl/Viewer3D/Models3D/Viewer3DModel.qml")
                    }
                } else if (!_keepSceneAlive) {
                    viewer3DLoader.source = ""
                }
            }
        }
    }

    GuidedActionConfirmPanel {
        anchors.horizontalCenter:   mapHolder.horizontalCenter
        anchors.top:                mapHolder.top
        anchors.topMargin:          chromeTopInset + ScreenTools.defaultFontPixelHeight * 2
        z:                          QGroundControl.zOrderTopMost + 1
        guidedController:           _guidedController
        guidedValueSlider:          _guidedValueSlider
    }
}
