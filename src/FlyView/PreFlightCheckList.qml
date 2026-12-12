import QtQuick
import QtQuick.Controls
import QtQml.Models
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

ColumnLayout {
    objectName: "preFlightCheckList"
    spacing: 0.8 * ScreenTools.defaultFontPixelWidth

    property real _verticalMargin: ScreenTools.defaultFontPixelHeight / 2
    property Item _firstHeader:    null   ///< SectionHeader of the first group
    readonly property real _headerLineGap: 2

    Loader {
        id:     modelContainer
        source: "qrc:/qml/QGroundControl/FlyView/DefaultChecklist.qml"

        onLoaded: _updateCustomGroup()
    }

    Component {
        id: customGroupComponent

        PreFlightCheckGroup { }
    }

    Component {
        id: customCheckComponent

        PreFlightCheckButton { }
    }

    QGCPopupDialogFactory {
        id:                 editDialogFactory
        dialogComponent:    editDialogComponent
    }

    Component {
        id: editDialogComponent

        PreFlightChecklistEditDialog { }
    }

    Connections {
        target: _appSettings.customChecklists
        function onRawValueChanged() { _updateCustomGroup() }
    }

    property bool allChecksPassed:  false
    property bool prerequisitesPassed: true ///< Checks which must pass before this list's, such as the pre-vehicle checks
    property var  vehicleCopy:      globals.activeVehicle

    property bool overridden:       false   ///< the user flies without the checklist passing, until it is reset
    readonly property bool checklistPassed: (allChecksPassed && prerequisitesPassed) || overridden

    readonly property string vehicleKind:   PreFlightVehicleKind.of(globals.activeVehicle ? globals.activeVehicle
                                                                                         : QGroundControl.multiVehicleManager.offlineEditingVehicle)
    readonly property var    _appSettings:  QGroundControl.settingsManager.appSettings
    property Item _customGroup: null

    // The same checklist file can serve several kinds, so the custom checks follow the kind as well
    onVehicleKindChanged: Qt.callLater(_updateCustomGroup)

    onVehicleCopyChanged: {
        overridden = false
        if (checkListRepeater.model) {
            checkListRepeater.model.reset()
        }
    }

    onChecklistPassedChanged: {
        if (checklistPassed) {
            globals.activeVehicle.checkListState = Vehicle.CheckListPassed
        } else {
            globals.activeVehicle.checkListState = Vehicle.CheckListFailed
        }
    }

    Binding {
        target:     checkListRepeater.model
        property:   "prerequisitesPassed"
        value:      prerequisitesPassed
        when:       !!checkListRepeater.model
    }

    function reset() {
        overridden = false
        if (checkListRepeater.model) {
            checkListRepeater.model.reset()
        }
    }

    /// The custom check texts for @a kind, from the customChecklists setting
    function customChecks(kind) {
        let all = {}
        try {
            all = JSON.parse(_appSettings.customChecklists.rawValue)
        } catch (e) {
            return []
        }
        const list = all ? all[kind] : undefined
        return Array.isArray(list) ? list.filter(text => typeof text === "string" && text.trim() !== "") : []
    }

    // The custom checks are a last group added to the loaded model
    function _updateCustomGroup() {
        const model = modelContainer.item ? modelContainer.item.model : null
        if (_customGroup) {
            for (let i = 0; model && i < model.count; i++) {
                if (model.get(i) === _customGroup) {
                    model.remove(i)
                    break
                }
            }
            _customGroup.destroy()
            _customGroup = null
        }
        if (!model) {
            return
        }
        const checks = customChecks(vehicleKind)
        if (checks.length > 0) {
            // Owned by the loaded checklist, so it goes when another checklist is loaded
            _customGroup = customGroupComponent.createObject(modelContainer.item, { name: qsTr("Your checks") })
            for (const text of checks) {
                customCheckComponent.createObject(_customGroup.contentColumn, { manualText: text.trim() })
            }
            model.append(_customGroup)
        }
        groupPassedChanged()
    }

    function _confirmOverride() {
        QGroundControl.showMessageDialog(this, qsTr("Override Checklist"),
                                         qsTr("Arm without completing the checklist? It stays overridden until it is reset."),
                                         Dialog.Yes | Dialog.No,
                                         function() { overridden = true })
    }

    function groupPassedChanged() {
        const model = checkListRepeater.model
        if (!model) {
            return
        }
        model.updateGroupLocks()
        allChecksPassed = model.isPassed()
    }

    //-- Pick a checklist model that matches the current airframe type (if any)
    function _updateModel() {
        var vehicle = globals.activeVehicle
        if (!vehicle) {
            vehicle = QGroundControl.multiVehicleManager.offlineEditingVehicle
        }

        if(vehicle.boat) {
            modelContainer.source = "qrc:/qml/QGroundControl/FlyView/BoatChecklist.qml"
        } else if(vehicle.multiRotor) {
            modelContainer.source = "qrc:/qml/QGroundControl/FlyView/MultiRotorChecklist.qml"
        } else if(vehicle.vtol) {
            modelContainer.source = "qrc:/qml/QGroundControl/FlyView/VTOLChecklist.qml"
        } else if(vehicle.rover) {
            modelContainer.source = "qrc:/qml/QGroundControl/FlyView/RoverChecklist.qml"
        } else if(vehicle.sub) {
            modelContainer.source = "qrc:/qml/QGroundControl/FlyView/SubChecklist.qml"
        } else if(vehicle.fixedWing) {
            modelContainer.source = "qrc:/qml/QGroundControl/FlyView/FixedWingChecklist.qml"
        } else {
            modelContainer.source = "qrc:/qml/QGroundControl/FlyView/DefaultChecklist.qml"
        }
        return
    }

    Component.onCompleted: {
        _updateModel()
    }

    onVisibleChanged: {
        if(globals.activeVehicle) {
            if(visible) {
                _updateModel()
            }
        }
    }

    // Zero-height row so the Reset button floats over the first group header's empty right side
    Item {
        Layout.fillWidth:       true
        Layout.preferredHeight: 0
        Layout.bottomMargin:    -parent.spacing
        z:                      1

        Row {
            anchors.right:      parent.right
            y:                  _firstHeader ? Math.max(0, _firstHeader.height - _firstHeader.bottomPadding - height - _headerLineGap) : 0
            spacing:            ScreenTools.defaultFontPixelWidth / 2

            QGCButton {
                objectName:     "preFlightCheckListOverrideButton"
                small:          true
                text:           qsTr("Override")
                visible:        _appSettings.enforceChecklist.rawValue && !checklistPassed
                onClicked:      _confirmOverride()
            }

            QGCButton {
                objectName:     "preFlightCheckListEditButton"
                small:          true
                text:           qsTr("Edit")
                onClicked:      editDialogFactory.open({ kind: vehicleKind })
            }

            QGCButton {
                objectName:     "preFlightCheckListResetButton"
                small:          true
                text:           qsTr("Reset")
                onClicked:      reset()
            }
        }
    }

    QGCLabel {
        Layout.fillWidth:   true
        visible:            overridden
        wrapMode:           Text.WordWrap
        color:              qgcPal.warningText
        text:               qsTr("Checklist overridden. Reset it to check again.")
    }

    QGCPalette { id: qgcPal }

    // All check list items
    Repeater {
        id:     checkListRepeater
        model:  modelContainer.item.model

        onItemAdded: (index, item) => {
            if (index === 0 && item.headerItem) {
                _firstHeader = item.headerItem
                // Nothing precedes the first group, so drop the header's separation from the tab bar
                _firstHeader.showSpacer = false
                _firstHeader.topPadding = 0
            }
        }
    }
}
