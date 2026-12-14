import QGroundControl
import QGroundControl.Controls
import QGroundControl.Viewer3D
import QtQuick3D
import QtQuick3D.Helpers

Node {
    id: vehicle3DBody

    // Mission altitudes are above home, so with terrain relief they start from the ground at home
    property var _altitudeBias: _viewer3DSetting.altitudeBias.rawValue + _terrainOffset
    property var _backendQml: null
    property Node _camera: null
    property var _cityMap: null                 ///< CityMapGeometry, for the buildings the mission passes through
    property var _terrain: null                 ///< Viewer3DTerrainGeometry, for the ground at home
    readonly property real _terrainOffset: (_terrain && _terrain.relief && _vehicle && _vehicle.homePosition.isValid)
                                           ? _terrain.reliefAt(_vehicle.homePosition) : 0
    readonly property real _buildingClearance: 5   ///< meters a mission must keep above the roofs
    property var conflictLabels: []             ///< the mission legs through buildings, as "3 → 4"
    property var _trackLastPoint: null
    property var _missionController: (_planMasterController) ? (_planMasterController.missionController) : (null)
    property var _planMasterController: null
    property bool _rtlActive: false
    property var _vehicle: null
    property var _viewer3DSetting: QGroundControl.settingsManager.viewer3DSettings
    property alias waypointConeModel: _waypointConeModel
    readonly property alias vehicleModel: _vehicleModel
    property alias waypointInstancing: waypointInstancing

    function addMissionItemsToListModel() {
        missionWaypointListModel.clear();
        waypointInstancing.selectedIndex = -1;
        waypointInstancing.clear();
        var _geo2EnuCopy = geo2Enu;
        var launchItemCoordinate = null;
        var _missionItemPrevious = null;
        _rtlActive = false;

        for (var i = 0; i < _missionController.visualItems.count; i++) {
            var _missionItem = _missionController.visualItems.get(i);
            if (isLaunchItem(_missionItem)) {
                launchItemCoordinate = _missionItem.coordinate;
                continue;
            }
            if (isItemAcceptable(_missionItem)) {
                if (isReturnToLaunchItem(_missionItem)) {
                    _rtlActive = true;
                    _geo2EnuCopy.coordinate = (_vehicle.homePosition) ? (_vehicle.homePosition) : (_missionItem.coordinate);
                    _geo2EnuCopy.coordinate.altitude = _missionItemPrevious.altitude.value;
                } else {
                    _geo2EnuCopy.coordinate = _missionItem.coordinate;
                    _geo2EnuCopy.coordinate.altitude = _missionItem.altitude.value;
                }
                var name = getItemName(_missionItem);
                var lx = _geo2EnuCopy.localCoordinate.x;
                var ly = _geo2EnuCopy.localCoordinate.y;
                var lz = _geo2EnuCopy.coordinate.altitude;
                missionWaypointListModel.append({
                    "x": lx,
                    "y": ly,
                    "z": lz,
                    "itemName": name,
                    "index": _missionItem.sequenceNumber
                });
                waypointInstancing.addEntry(Qt.vector3d(lx * 10, ly * 10, (lz + _altitudeBias) * 10), Qt.vector3d(0.1, 0.1, 0.1), Quaternion.fromEulerAngles(Qt.vector3d(90, 0, 0)), waypointColor(name));
                if (name === "L" || name === "W") {
                    _missionItemPrevious = _missionItem;
                }
            }
        }
    }

    function addSegmentToMissionPathModel() {
        pathInstancing.clear();
        var _geo2EnuCopy = geo2Enu;
        var labels = [];

        var _missionItem;
        var _missionItemPrevious = null;
        var launchItemCoordinate;

        for (var i = 0; i < _missionController.visualItems.count; i++) {
            _missionItem = _missionController.visualItems.get(i);
            if (isLaunchItem(_missionItem)) {
                launchItemCoordinate = _missionItem.coordinate;
                continue;
            }
            if (_missionItem.isTakeoffItem) {
                _missionItemPrevious = _missionItem;
                continue;
            }
            if (_missionItemPrevious === null) {
                continue;
            }
            if (getItemName(_missionItem) === "L" || getItemName(_missionItem) === "W") {
                _geo2EnuCopy.coordinate = _missionItemPrevious.coordinate;
                _geo2EnuCopy.coordinate.altitude = _missionItemPrevious.altitude.value;
                var p1 = Qt.vector3d(_geo2EnuCopy.localCoordinate.x * 10, _geo2EnuCopy.localCoordinate.y * 10, (_geo2EnuCopy.coordinate.altitude + _altitudeBias) * 10);

                if (isReturnToLaunchItem(_missionItem)) {
                    _geo2EnuCopy.coordinate = (_vehicle.homePosition) ? (_vehicle.homePosition) : (_missionItem.coordinate);
                    _geo2EnuCopy.coordinate.altitude = _missionItemPrevious.altitude.value;
                } else {
                    _geo2EnuCopy.coordinate = _missionItem.coordinate;
                    _geo2EnuCopy.coordinate.altitude = _missionItem.altitude.value;
                }
                var p2 = Qt.vector3d(_geo2EnuCopy.localCoordinate.x * 10, _geo2EnuCopy.localCoordinate.y * 10, (_geo2EnuCopy.coordinate.altitude + _altitudeBias) * 10);

                var color = isReturnToLaunchItem(_missionItem) ? "red" : "orange";
                var width = 8;
                // The check works in meters above the scene's ground, without the drawing scale of 10
                if (_cityMap && _cityMap.pathConflicts([p1.times(0.1), p2.times(0.1)], _buildingClearance).length > 0) {
                    color = "#ff1744";
                    width = 16;
                    labels.push(qsTr("%1 → %2").arg(_missionItemPrevious.sequenceNumber).arg(_missionItem.sequenceNumber));
                }
                pathInstancing.addLineSegment(p1, p2, width, color);
                _missionItemPrevious = _missionItem;
            }
        }
        conflictLabels = labels;
    }

    function refreshMission() {
        if (!_missionController) {
            return;
        }
        addMissionItemsToListModel();
        addSegmentToMissionPathModel();
    }

    /// A point of the flown track in drawing units: its altitude above home, as the mission's
    function trackPoint(coordinate) {
        geo2Enu.coordinate = coordinate;
        var home = _vehicle ? _vehicle.homePosition : null;
        var altitude = (home && home.isValid && !isNaN(coordinate.altitude)) ? coordinate.altitude - home.altitude : 0;
        return Qt.vector3d(geo2Enu.localCoordinate.x * 10, geo2Enu.localCoordinate.y * 10, (altitude + _altitudeBias) * 10);
    }

    function addTrackPoint(coordinate) {
        var point = trackPoint(coordinate);
        if (_trackLastPoint) {
            trackInstancing.addLineSegment(_trackLastPoint, point, 4, "#00e5ff");
        }
        _trackLastPoint = point;
    }

    function rebuildTrack() {
        trackInstancing.clear();
        _trackLastPoint = null;
        if (!_vehicle) {
            return;
        }
        var points = _vehicle.trajectoryPoints.list();
        for (var i = 0; i < points.length; i++) {
            addTrackPoint(points[i]);
        }
    }

    function getItemName(missionItem) {
        if (isLaunchItem(missionItem) || isReturnToLaunchItem(missionItem)) {
            return qsTr("L");
        }

        if (missionItem.isTakeoffItem) {
            return qsTr("T"); //Takeoff
        }

        if (missionItem.specifiesCoordinate) {
            switch (missionItem.command) {
            case 16:
                return qsTr("W"); //Waypoint
            case 22:
                return qsTr("T"); //Takeoff
            case 195:
                return qsTr("R"); //ROI
            case 201:
                return qsTr("R"); //ROI DEPRECATED
            }
        }
        return qsTr("null");
    }

    function isItemAcceptable(missionItem) {
        const acceptableCmdIds = [16 // Waypoint
            , 20 // Return To Launch
            , 22 //Takeoff
            , 195 // ROI
            , 201 // ROI DEPRECATED
            ,]; // based on MavCmdInfoCommon.json file
        return acceptableCmdIds.includes(missionItem.command);
    }

    function isLaunchItem(missionItem) {
        return missionItem.abbreviation === "L";
    }

    function isReturnToLaunchItem(missionItem) {
        return missionItem.command === 20;
    }

    function waypointColor(itemName) {
        if (itemName === "T")
            return "green";
        if (itemName === "R")
            return "red";
        if (itemName === "L")
            return "orange";
        return "black";
    }

    Viewer3DGeoCoordinateType {
        id: geo2Enu

        gpsRef: _backendQml.gpsRef
    }

    ListModel {
        id: missionWaypointListModel
    }

    on_AltitudeBiasChanged: {
        refreshMission();
        rebuildTrack();
    }

    Component.onCompleted: rebuildTrack()

    Component.onDestruction: {
        // This is necessary insurance to prevent crashes after destruction when "keepSceneAlive" setting is disabled.
        missionWaypointListModel.clear()
    }

    Viewer3DVehicleModel {
        id: _vehicleModel

        objectName: "viewer3DDroneModel"

        altitudeBias: _altitudeBias
        gpsRef: _backendQml.gpsRef
        vehicle: _vehicle
    }

    Viewer3DInstancing {
        id: waypointInstancing

    }

    Model {
        id: _waypointConeModel

        instancing: waypointInstancing
        instancingLodMax: 5000
        opacity: 0.8
        pickable: true
        source: "#Cone"

        materials: DefaultMaterial {
            diffuseColor: "white"
        }
    }

    Repeater3D {
        model: missionWaypointListModel

        delegate: Node {
            position: Qt.vector3d(model.x * 10, model.y * 10, (model.z + _altitudeBias) * 10)

            // Billboard: copy the camera's orientation so the label plane stays
            // parallel to the screen and upright. LookAtNode is unsuitable here
            // because it assumes a Y-up world while this scene is Z-up.
            Node {
                position.x: -6
                position.z: 30
                rotation: vehicle3DBody._camera ? vehicle3DBody._camera.sceneRotation : Qt.quaternion(1, 0, 0, 0)

                // Plain Text (not QGCLabel): QGCLabel sets font.pointSize, and
                // combining that with the fixed pixelSize needed here makes Qt
                // warn "Both point size and pixel size set".
                Text {
                    color: "black"
                    font.family: ScreenTools.normalFontFamily
                    font.pixelSize: 20
                    text: (model.itemName === "W") ? String(model.index) : model.itemName
                }
            }
        }
    }

    Viewer3DInstancing {
        id: pathInstancing

    }

    Model {
        instancing: pathInstancing
        instancingLodMax: 8000
        source: "#Cylinder"

        materials: DefaultMaterial {
            diffuseColor: "white"
        }
    }

    Viewer3DInstancing {
        id: trackInstancing

    }

    // The flown track
    Model {
        instancing: trackInstancing
        instancingLodMax: 8000
        source: "#Cylinder"

        materials: DefaultMaterial {
            diffuseColor: "white"
        }
    }

    Connections {
        function onVisualItemsReset() {
            addMissionItemsToListModel();
            addSegmentToMissionPathModel();
        }

        enabled: target !== null
        target: _missionController
    }

    Connections {
        function onGpsRefChanged() {
            refreshMission();
            rebuildTrack();
        }

        enabled: target !== null
        target: _backendQml
    }

    Connections {
        function onRevisionChanged() {
            addSegmentToMissionPathModel();
        }

        enabled: target !== null
        target: _cityMap
    }

    // The track follows the points as they are added; the vehicle model shows where it is since
    Connections {
        function onPointAdded(coordinate) {
            addTrackPoint(coordinate);
        }

        function onPointsCleared() {
            rebuildTrack();
        }

        enabled: target !== null
        target: _vehicle ? _vehicle.trajectoryPoints : null
    }

    Connections {
        function onHomePositionChanged() {
            if (_rtlActive) {
                addMissionItemsToListModel();
                addSegmentToMissionPathModel();
            }
            rebuildTrack();
        }

        enabled: target !== null
        target: _vehicle
    }
}
