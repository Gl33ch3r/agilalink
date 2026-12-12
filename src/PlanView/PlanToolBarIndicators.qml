import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtPositioning

import QGroundControl
import QGroundControl.AppSettings
import QGroundControl.Controls
import QGroundControl.FactControls
import QGroundControl.Toolbar

// Plan file and vehicle actions, along the bottom of the Plan view's mission tile
RowLayout {
    id: root

    required property var planMasterController

    property var _planMasterController: planMasterController
    property var _missionController: _planMasterController.missionController
    property var _geoFenceController: _planMasterController.geoFenceController
    property var _rallyPointController: _planMasterController.rallyPointController
    property bool _controllerOffline: _planMasterController.offline
    property var _saveDirty: _planMasterController.dirtyForSave
    property var _uploadDirty: _planMasterController.dirtyForUpload
    property var _syncInProgress: _planMasterController.syncInProgress
    property var _visualItems: _missionController.visualItems
    property bool _hasPlanItems: _planMasterController.containsItems

    readonly property real _margins: ScreenTools.defaultFontPixelWidth

    signal toolbarButtonClicked()

    function _uploadClicked() {
        _planMasterController.upload()
    }

    /// Opens the offline map editor on the plan's area, with a margin around it, or on the map view without a plan
    function _saveMapClicked() {
        const editor = offlineMapEditorComponent.createObject(mainWindow.contentItem)
        let north = -90, south = 90, east = -180, west = 180
        const extend = (coordinate) => {
            if (coordinate && coordinate.isValid) {
                north = Math.max(north, coordinate.latitude)
                south = Math.min(south, coordinate.latitude)
                east = Math.max(east, coordinate.longitude)
                west = Math.min(west, coordinate.longitude)
            }
        }
        for (let i = 0; i < _visualItems.count; i++) {
            const item = _visualItems.get(i)
            if (!item.specifiesCoordinate) {
                continue
            }
            extend(item.coordinate)
            extend(item.exitCoordinate)
            const area = item.surveyAreaPolygon || item.structurePolygon
            if (area) {
                for (let j = 0; j < area.path.length; j++) {
                    extend(area.path[j])
                }
            }
        }
        if (north < south) {
            editor.addNewSet()
            return
        }
        // A fifth of the plan's size around it, and never less than about 500 m
        const margin = Math.max((north - south) * 0.2, (east - west) * 0.2, 0.005)
        editor.addNewSetForRegion(QtPositioning.rectangle(QtPositioning.coordinate(north + margin, west - margin),
                                                          QtPositioning.coordinate(south - margin, east + margin)))
    }

    function _downloadClicked() {
        if (_saveDirty) {
            QGroundControl.showMessageDialog(root, qsTr("Download"),
                                         qsTr("You have unsaved changes. Downloading from the Vehicle will lose these changes. Are you sure?"),
                                         Dialog.Yes | Dialog.Cancel,
                                         function() { _planMasterController.loadFromVehicle() })
        } else {
            _planMasterController.loadFromVehicle()
        }
    }

    function _openButtonClicked() {
        // Unsent changes don't matter when offline or when the plan is safely saved to a file
        let planSafeOnDisk = !_saveDirty && _planMasterController.currentPlanFile !== ""
        let unsentChanges = _uploadDirty && !_controllerOffline && !planSafeOnDisk
        if (_saveDirty || unsentChanges) {
            let msg
            if (_saveDirty && unsentChanges) {
                msg = qsTr("You have unsaved/unsent changes. Loading a new Plan will lose these changes. Are you sure?")
            } else if (_saveDirty) {
                msg = qsTr("You have unsaved changes. Loading a new Plan will lose these changes. Are you sure?")
            } else {
                msg = qsTr("You have unsent changes. Loading a new Plan will lose these changes. Are you sure?")
            }
            QGroundControl.showMessageDialog(root, qsTr("Open Plan"),
                                        msg,
                                        Dialog.Yes | Dialog.Cancel,
                                        function() { _planMasterController.loadFromSelectedFile() } )
        } else {
            _planMasterController.loadFromSelectedFile()
        }
    }

    function _saveButtonClicked() {
        if (_planMasterController.currentPlanFile === "") {
            _planMasterController.saveToSelectedFile()
        } else if (_planMasterController.checkReadyForSaveUpload(true /* save */)) {
            _planMasterController.saveToCurrent()
        }
    }

    function _saveAsKMLClicked() {
        // Don't save if we only have Mission Settings item
        if (_visualItems.count > 1) {
            _planMasterController.saveKmlToSelectedFile()
        }
    }

    function _storageClearButtonClicked() {
        QGroundControl.showMessageDialog(root, qsTr("Clear"),
                                     qsTr("Are you sure you want to remove all the items from the plan editor?"),
                                     Dialog.Yes | Dialog.Cancel,
                                     function() { _planMasterController.removeAll(); })
    }

    function _vehicleClearButtonClicked() {
        QGroundControl.showMessageDialog(root, qsTr("Clear"),
                                     qsTr("Are you sure you want to remove the plan from the vehicle and the plan editor?"),
                                     Dialog.Yes | Dialog.Cancel,
                                     function() {
                                        _planMasterController.removeAllFromVehicle()
                                     })
    }

    function _clearClicked() {
        if (_planMasterController.offline) {
            _storageClearButtonClicked();
        } else {
            _vehicleClearButtonClicked();
        }
    }

    spacing: ScreenTools.defaultFontPixelWidth

    QGCPalette { id: qgcPal }

    QGCButton {
        objectName: "planToolbar_openButton"
        Layout.preferredWidth: ScreenTools.implicitButtonHeight
        Layout.minimumWidth: ScreenTools.implicitButtonHeight
        showBorder: false
        iconSource: "/qmlimages/FileDoc.svg"
        enabled: !_planMasterController.syncInProgress
        ToolTip.visible: hovered
        ToolTip.text: qsTr("Open")
        Accessible.name: qsTr("Open")
        onClicked: { toolbarButtonClicked(); _openButtonClicked() }
    }

    QGCButton {
        objectName: "planToolbar_clearButton"
        Layout.preferredWidth: ScreenTools.implicitButtonHeight
        Layout.minimumWidth: ScreenTools.implicitButtonHeight
        showBorder: false
        iconSource: "/res/TrashCan.svg"
        enabled: !_syncInProgress
        ToolTip.visible: hovered
        ToolTip.text: qsTr("Clear")
        Accessible.name: qsTr("Clear")
        onClicked: { toolbarButtonClicked(); _clearClicked() }
    }

    QGCButton {
        objectName: "planToolbar_hamburgerButton"
        Layout.preferredWidth: ScreenTools.implicitButtonHeight
        Layout.minimumWidth: ScreenTools.implicitButtonHeight
        showBorder: false
        iconSource: "qrc:/qmlimages/Hamburger.svg"
        ToolTip.visible: hovered
        ToolTip.text: qsTr("More")
        Accessible.name: qsTr("More")

        onClicked: {
            let position = Qt.point(width / 2, 0)
            // For some strange reason using mainWindow in mapToItem doesn't work, so we use globals.parent instead which also gets us mainWindow
            position = mapToItem(globals.parent, position)
            var dropPanel = hamburgerDropPanelComponent.createObject(mainWindow, { clickRect: Qt.rect(position.x, position.y, 0, 0) })
            dropPanel.open()
        }
    }

    QGCButton {
        objectName: "planToolbar_saveButton"
        Layout.fillWidth: true
        // Share what the icon buttons leave rather than claiming a full button width each
        Layout.preferredWidth: 1
        text: qsTr("Save")
        iconSource: "/qmlimages/FileDoc.svg"
        enabled: !_syncInProgress && _hasPlanItems
        primary: _saveDirty
        onClicked: { toolbarButtonClicked(); _saveButtonClicked() }
    }

    QGCButton {
        id: uploadButton
        objectName: "planToolbar_uploadButton"
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        text: !_controllerOffline && root.width > ScreenTools.defaultFontPixelHeight * 26 ? qsTr("Upload to vehicle") : qsTr("Upload")
        iconSource: "/qmlimages/ActionUp.svg"
        enabled: !_syncInProgress && _hasPlanItems && !_controllerOffline
        visible: !_syncInProgress
        primary: _uploadDirty && !_controllerOffline
        onClicked: { toolbarButtonClicked(); _uploadClicked() }
    }

    Component {
        id: offlineMapEditorComponent

        OfflineMapEditor {
            objectName:     "planView_offlineMapEditor"
            anchors.fill:   parent
            z:              QGroundControl.zOrderTopMost
        }
    }

    Component {
        id: hamburgerDropPanelComponent

        DropPanel {
            id: dropPanel
            onClosed: destroy()

            sourceComponent: Component {
                ColumnLayout {
                    spacing: ScreenTools.defaultFontPixelHeight / 2

                    QGCButton {
                        objectName: "planToolbar_saveAsButton"
                        Layout.fillWidth: true
                        text: qsTr("Save as...")
                        enabled: !_syncInProgress && _hasPlanItems

                        onClicked: {
                            dropPanel.close()
                            _planMasterController.saveToSelectedFile()
                        }
                    }

                    QGCButton {
                        Layout.fillWidth: true
                        text: qsTr("Save as KML")
                        enabled: !_syncInProgress && _hasPlanItems

                        onClicked: {
                            dropPanel.close()
                            _saveAsKMLClicked()
                        }
                    }

                    QGCButton {
                        objectName: "planToolbar_saveMapButton"
                        Layout.fillWidth: true
                        text: qsTr("Save map for offline use")

                        onClicked: {
                            dropPanel.close()
                            _saveMapClicked()
                        }
                    }

                    QGCButton {
                        Layout.fillWidth: true
                        text: qsTr("Download")
                        enabled: !_syncInProgress && !_controllerOffline
                        visible: !_syncInProgress

                        onClicked: {
                            dropPanel.close()
                            _downloadClicked()
                        }
                    }
                }
            }
        }
    }
}
