import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

/// Edits the custom checks the preflight checklist adds for each vehicle type, kept in the customChecklists setting
QGCPopupDialog {
    id:         root
    title:      qsTr("Edit Checklist")
    buttons:    Dialog.Save | Dialog.Cancel

    property string kind: "other"   ///< the vehicle type shown first

    property var    _lists:     ({})    ///< the edited checks of every type, saved on accept
    property string _shownKind: ""
    readonly property var _appSettings: QGroundControl.settingsManager.appSettings

    function _storeShown() {
        if (_shownKind === "") {
            return
        }
        let texts = []
        for (let i = 0; i < checksModel.count; i++) {
            const text = checksModel.get(i).text.trim()
            if (text !== "") {
                texts.push(text)
            }
        }
        _lists[_shownKind] = texts
    }

    function _show(newKind) {
        _storeShown()
        _shownKind = newKind
        checksModel.clear()
        const texts = Array.isArray(_lists[newKind]) ? _lists[newKind] : []
        for (const text of texts) {
            checksModel.append({ text: text })
        }
    }

    onAccepted: {
        _storeShown()
        let saved = {}
        for (const key of PreFlightVehicleKind.kinds) {
            if (Array.isArray(_lists[key]) && _lists[key].length > 0) {
                saved[key] = _lists[key]
            }
        }
        _appSettings.customChecklists.rawValue = JSON.stringify(saved)
    }

    Component.onCompleted: {
        try {
            const parsed = JSON.parse(_appSettings.customChecklists.rawValue)
            _lists = (parsed && typeof parsed === "object") ? parsed : {}
        } catch (e) {
            _lists = {}
        }
        kindCombo.currentIndex = Math.max(0, PreFlightVehicleKind.kinds.indexOf(kind))
        _show(PreFlightVehicleKind.kinds[kindCombo.currentIndex])
    }

    ListModel { id: checksModel }

    ColumnLayout {
        spacing: ScreenTools.defaultFontPixelHeight / 2

        RowLayout {
            spacing: ScreenTools.defaultFontPixelWidth

            QGCLabel { text: qsTr("Vehicle type") }

            QGCComboBox {
                id:                     kindCombo
                objectName:             "checklistEditKindCombo"
                Layout.fillWidth:       true
                model:                  PreFlightVehicleKind.kinds.map(key => PreFlightVehicleKind.label(key))
                onActivated: (index) => root._show(PreFlightVehicleKind.kinds[index])
            }
        }

        QGCLabel {
            Layout.preferredWidth:  ScreenTools.defaultFontPixelWidth * 50
            wrapMode:               Text.WordWrap
            color:                  QGroundControl.globalPalette.textSecondary
            text:                   qsTr("These checks come last in the checklist of this vehicle type, under \"Your checks\".")
        }

        QGCLabel {
            visible:    checksModel.count === 0
            text:       qsTr("No checks of your own yet.")
        }

        Repeater {
            model: checksModel

            RowLayout {
                required property int    index
                required property string text

                spacing: ScreenTools.defaultFontPixelWidth / 2

                QGCTextField {
                    objectName:             "checklistEditText" + index
                    Layout.preferredWidth:  ScreenTools.defaultFontPixelWidth * 44
                    text:                   parent.text
                    placeholderText:        qsTr("Check, e.g. Life jackets on board?")
                    onTextChanged:          checksModel.setProperty(parent.index, "text", text)
                }

                QGCButton {
                    text:       qsTr("Remove")
                    onClicked:  checksModel.remove(parent.index)
                }
            }
        }

        QGCButton {
            objectName: "checklistEditAddButton"
            text:       qsTr("Add check")
            onClicked:  checksModel.append({ text: "" })
        }
    }
}
