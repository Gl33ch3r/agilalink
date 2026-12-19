import QtPositioning
import QtQuick
import QtQuick.Controls
import QtQuick3D

import QGroundControl
import QGroundControl.Controls

View3D {
    id: topView

    objectName: "viewer3DView"

    readonly property real _viewDistance: 50000
    readonly property var _gpsRef: QGCViewer3DManager.gpsRef
    readonly property var _vehicle: QGroundControl.multiVehicleManager.activeVehicle
    readonly property bool _mapLoaded: QGCViewer3DManager.mapProvider ? QGCViewer3DManager.mapProvider.mapLoaded : false

    // Exposed so FlyView can position the scale bar alongside the other widgets
    readonly property Viewer3DCameraController cameraController: _cameraController

    /// Where the view looks from: "free" orbits the scene, "chase" follows the active vehicle and "fpv" looks out of
    /// its camera
    property string cameraMode: "free"
    /// Room the window's floating chrome covers at the top and the left; the camera switch keeps clear of it
    property real topInset: 0
    property real leftInset: 0
    readonly property var _activeVehicleModel: {
        if (!vehicle3DLoader.item || !_vehicle) {
            return null;
        }
        for (var i = 0; i < vehicle3DLoader.item.count; i++) {
            var item = vehicle3DLoader.item.objectAt(i);
            if (item && item._vehicle === _vehicle) {
                return item.vehicleModel;
            }
        }
        return null;
    }
    readonly property bool _vehicleCamera: cameraMode !== "free" && _activeVehicleModel !== null

    // Set by the buildings and ground once loaded, for the vehicles' missions and tracks
    property var cityMap: null
    property var terrainGeometry: null
    // The mission legs through buildings of the active vehicle
    readonly property var _conflictLabels: {
        if (!vehicle3DLoader.item || !_vehicle) {
            return [];
        }
        for (var i = 0; i < vehicle3DLoader.item.count; i++) {
            var item = vehicle3DLoader.item.objectAt(i);
            if (item && item._vehicle === _vehicle) {
                return item.conflictLabels;
            }
        }
        return [];
    }

    camera: !_vehicleCamera ? standAloneScene.cameraOne
                            : (cameraMode === "fpv" ? _activeVehicleModel.fpvCamera : _activeVehicleModel.chaseCamera)

    environment: SceneEnvironment {
        antialiasingMode: SceneEnvironment.MSAA
        antialiasingQuality: SceneEnvironment.High
        backgroundMode: SceneEnvironment.Color
        clearColor: _skyColor

        fog: Fog {
            color: _skyColor
            depthCurve: 1.0
            depthEnabled: true
            depthFar: _viewDistance
            depthNear: 1000
            enabled: true
        }
    }

    QGCPalette { id: qgcPal }

    readonly property color _skyColor: qgcPal.window
    importScene: CameraLightModel {
        id: standAloneScene

        cameraHeading: cameraController.heading
        cameraTilt: cameraController.tilt
        cameraZoom: cameraController.distance
        orbitCenter: cameraController.orbitCenter
        viewDistance: _viewDistance
    }

    Viewer3DCameraController {
        id: _cameraController

        fieldOfView: standAloneScene.cameraOne.fieldOfView
        viewportSize: Qt.size(topView.width, topView.height)
    }

    function _resetCameraForContent() {
        if (_mapLoaded) {
            cameraController.reset();
        } else {
            // Without an OSM map there is no terrain; a top-down view shows
            // nothing useful. Look at the vehicle from the side, slightly above.
            cameraController.lookAt(Qt.vector3d(0, 0, 0), 0, 75, 400);
        }
    }

    Component.onCompleted: {
        vehicle3DLoader.active = true;
        mapGeometryLoader.active = true;
        _resetCameraForContent();
    }
    on_GpsRefChanged: {
        _resetCameraForContent();
    }
    on_MapLoadedChanged: {
        _resetCameraForContent();
    }

    Component {
        id: buildingsGeometryComponent

        Node {
            Model {
                id: cityMapModel

                scale: Qt.vector3d(10, 10, 10)
                visible: true

                geometry: CityMapGeometry {
                    id: cityMapGeometry

                    mapProvider: QGCViewer3DManager.mapProvider
                    terrain: terrainGeometryManager
                    modelName: "city_map"
                    // The online provider loads the buildings around the vehicle, else around the scene's place
                    center: (topView._vehicle && topView._vehicle.coordinate.isValid) ? topView._vehicle.coordinate : topView._gpsRef
                }
                materials: [
                    PrincipledMaterial {
                        baseColor: "gray"
                        indexOfRefraction: 4.0
                        metalness: 0.1
                        opacity: 1.0
                        roughness: 0.5
                        specularAmount: 1.0
                    }
                ]
            }

            Model {
                id: pointModel

                scale: Qt.vector3d(10, 10, 10)
                visible: true

                geometry: Viewer3DTerrainGeometry {
                    id: terrainGeometryManager

                    refCoordinate: _gpsRef
                }
                materials: CustomMaterial {
                    property TextureInput someTextureMap: TextureInput {
                        texture: Texture {
                            textureData: _terrainTextureManager
                        }
                    }

                    fragmentShader: "/qml/QGroundControl/Viewer3D/ShaderFragment/earthMaterial.frag"
                    vertexShader: "/qml/QGroundControl/Viewer3D/ShaderVertex/earthMaterial.vert"
                }
            }

            Component.onCompleted: {
                topView.cityMap = cityMapGeometry;
                topView.terrainGeometry = terrainGeometryManager;
            }

            Viewer3DTerrainTexture {
                id: _terrainTextureManager

                readonly property var _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle

                // Without an OSM map: around the vehicle's home, else around where the scene is placed
                fallbackCenter: (_activeVehicle && _activeVehicle.homePosition.isValid) ? _activeVehicle.homePosition : _gpsRef
                mapProvider: QGCViewer3DManager.mapProvider

                onTextureGeometryDoneChanged: {
                    if (textureGeometryDone === true) {
                        terrainGeometryManager.sectorCount = tileCount.width;
                        terrainGeometryManager.stackCount = tileCount.height;
                        terrainGeometryManager.roiMin = roiMinCoordinate;
                        terrainGeometryManager.roiMax = roiMaxCoordinate;
                        terrainGeometryManager.updateEarthData();
                    }
                }
            }
        }
    }

    Loader3D {
        id: mapGeometryLoader

        active: false
        sourceComponent: buildingsGeometryComponent
    }

    Component {
        id: vehicle3DComponent

        Repeater3D {
            model: QGroundControl.multiVehicleManager.vehicles

            delegate: Viewer3DVehicleItems {
                _backendQml: QGCViewer3DManager
                _camera: standAloneScene.cameraOne
                _cityMap: topView.cityMap
                _terrain: topView.terrainGeometry
                _planMasterController: masterController
                _vehicle: object

                PlanMasterController {
                    id: masterController

                    Component.onCompleted: startStaticActiveVehicle(object)
                }
            }
        }
    }

    Loader3D {
        id: vehicle3DLoader

        active: false
        sourceComponent: vehicle3DComponent
    }

    Viewer3DCameraControls {
        anchors.fill: parent
        controller: cameraController
        // The vehicle points its own cameras
        enabled: !topView._vehicleCamera
    }

    Viewer3DFpvHud {
        anchors.fill: parent
        vehicle: topView._vehicle
        cameraPitch: topView._activeVehicleModel ? topView._activeVehicleModel.cameraPitch : 0
        cameraRoll: topView._activeVehicleModel ? topView._activeVehicleModel.cameraRoll : 0
        fieldOfView: topView._activeVehicleModel ? topView._activeVehicleModel.cameraFieldOfView : 60
        visible: topView._vehicleCamera && topView.cameraMode === "fpv"
    }

    // Where you look from, at the top left of the view, clear of the warnings centred at the top: back to the map, the
    // free 3D camera, behind the vehicle or out of its camera
    Rectangle {
        id: cameraModes

        objectName: "viewer3DCameraModes"
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: topView.leftInset + ScreenTools.defaultFontPixelHeight
        // Below the scale bar in the top left corner
        anchors.topMargin: topView.topInset + ScreenTools.defaultFontPixelHeight * 3.5
        width: cameraModeRow.implicitWidth + 6
        height: ScreenTools.defaultFontPixelHeight * 2.3
        radius: ScreenTools.defaultFontPixelHeight * 0.7
        color: qgcPal.glassStrong
        border.color: qgcPal.glassBorder
        visible: topView._vehicle !== null

        Row {
            id: cameraModeRow

            anchors.centerIn: parent
            spacing: 2

            Repeater {
                model: [
                    { mode: "map", name: "viewer3DCameraMap", text: qsTr("Map") },
                    { mode: "free", name: "viewer3DCameraFree", text: qsTr("3D") },
                    { mode: "chase", name: "viewer3DCameraChase", text: qsTr("Chase") },
                    { mode: "fpv", name: "viewer3DCameraFpv", text: qsTr("FPV") }
                ]

                AbstractButton {
                    id: modeButton

                    required property var modelData

                    objectName: modelData.name
                    implicitWidth: Math.max(modeLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 2.6, ScreenTools.defaultFontPixelHeight * 2.6)
                    implicitHeight: cameraModes.height - 6
                    hoverEnabled: !ScreenTools.isMobile
                    checkable: true
                    checked: topView.cameraMode === modelData.mode
                    text: modelData.text

                    background: Rectangle {
                        radius: cameraModes.radius - 3
                        color: modeButton.checked ? qgcPal.windowInset : (modeButton.hovered ? qgcPal.windowCard : "transparent")
                        border.color: modeButton.checked ? qgcPal.glassBorder : "transparent"
                    }

                    contentItem: QGCLabel {
                        id: modeLabel

                        text: modeButton.text
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.weight: Font.DemiBold
                        color: modeButton.checked ? qgcPal.textPrimary : qgcPal.textSecondary
                    }

                    onClicked: {
                        if (modelData.mode === "map") {
                            topView.cameraMode = "free";
                            QGCViewer3DManager.setDisplayMode(QGCViewer3DManager.Map);
                        } else {
                            topView.cameraMode = modelData.mode;
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        objectName: "viewer3DBuildingConflict"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: topView.topInset + ScreenTools.defaultFontPixelHeight
        width: conflictLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 3
        height: conflictLabel.implicitHeight + ScreenTools.defaultFontPixelHeight
        radius: height / 2
        color: Qt.alpha(qgcPal.window, 0.9)
        border.color: qgcPal.colorRed
        visible: topView._conflictLabels.length > 0

        QGCLabel {
            id: conflictLabel

            anchors.centerIn: parent
            color: qgcPal.colorRed
            text: qsTr("Mission passes through or just over buildings: %1").arg(topView._conflictLabels.join(", "))
        }
    }

    TapHandler {
        function deselectAllWaypoints() {
            if (!vehicle3DLoader.item)
                return;
            for (var i = 0; i < vehicle3DLoader.item.count; i++) {
                vehicle3DLoader.item.objectAt(i).waypointInstancing.selectedIndex = -1;
            }
        }

        onTapped: function (eventPoint) {
            if (!vehicle3DLoader.item)
                return;

            var models = [];
            for (var i = 0; i < vehicle3DLoader.item.count; i++) {
                models.push(vehicle3DLoader.item.objectAt(i).waypointConeModel);
            }

            var results = topView.pickSubset(eventPoint.position.x, eventPoint.position.y, models);
            if (results.length === 0) {
                deselectAllWaypoints();
                return;
            }

            var result = results[0];
            for (var i = 0; i < vehicle3DLoader.item.count; i++) {
                var vehicleItem = vehicle3DLoader.item.objectAt(i);
                if (result.objectHit === vehicleItem.waypointConeModel) {
                    vehicleItem.waypointInstancing.selectedIndex = result.instanceIndex;
                    return;
                }
            }

            deselectAllWaypoints();
        }
    }
}
