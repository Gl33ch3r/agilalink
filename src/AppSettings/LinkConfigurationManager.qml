import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FactControls

/// Saved links as cards, each with its status and actions, followed by a card that adds a link
QGCGroupBox {
    id: _root

    property var _linkManager: QGroundControl.linkManager

    readonly property real _cardMinWidth:   ScreenTools.defaultFontPixelHeight * 15
    readonly property real _cardSpacing:    ScreenTools.defaultFontPixelHeight * 0.75

    function _linkIcon(linkType) {
        switch (linkType) {
        case LinkConfiguration.TypeUdp:
        case LinkConfiguration.TypeTcp:
            return "/qmlimages/SetRTK.svg"
        case LinkConfiguration.TypeBluetooth:
            return "/qmlimages/SetGNSS.svg"
        case LinkConfiguration.TypeLogReplay:
            return "/qmlimages/SetLogging.svg"
        default:
            return "/qmlimages/SetCommLinks.svg"
        }
    }

    function _addLink() {
        var editingConfig = _linkManager.createConfiguration(ScreenTools.isSerialAvailable ? LinkConfiguration.TypeSerial : LinkConfiguration.TypeUdp, "")
        linkDialogFactory.open({ editingConfig: editingConfig, originalConfig: null })
    }

    heading:            qsTr("Links")
    headingIconSource:  "/qmlimages/SetCommLinks.svg"
    headingDescription: qsTr("AgilaLink also finds USB and UDP vehicles on its own")
    showDividers:       false

    GridLayout {
        id:                     cardGrid
        Layout.fillWidth:       true
        Layout.preferredWidth:  _root._cardMinWidth * 3 + columnSpacing * 2
        columns:                Math.max(1, Math.floor((width + columnSpacing) / (_root._cardMinWidth + columnSpacing)))
        columnSpacing:          _root._cardSpacing
        rowSpacing:             _root._cardSpacing

        // A lone card keeps a card's width rather than stretching across the row
        readonly property real _cardWidth: (width - columnSpacing * (columns - 1)) / columns

        Repeater {
            model: _linkManager.linkConfigurations

            Rectangle {
                id:                     linkCard
                objectName:             "linkCard_" + object.name
                Layout.fillWidth:       true
                Layout.preferredWidth:  _root._cardMinWidth
                Layout.maximumWidth:    cardGrid._cardWidth
                Layout.alignment:       Qt.AlignTop
                implicitHeight:         cardLayout.implicitHeight + _padding * 2
                radius:                 ScreenTools.defaultFontPixelHeight * 0.9
                color:                  qgcPal.windowCard
                border.color:           object.linkActive ? qgcPal.colorGreen : qgcPal.glassBorder
                visible:                !object.dynamic

                readonly property real _padding: ScreenTools.defaultFontPixelHeight * 0.9

                ColumnLayout {
                    id:                 cardLayout
                    x:                  linkCard._padding
                    y:                  linkCard._padding
                    width:              linkCard.width - linkCard._padding * 2
                    spacing:            ScreenTools.defaultFontPixelHeight * 0.75

                    RowLayout {
                        Layout.fillWidth:   true
                        spacing:            ScreenTools.defaultFontPixelWidth

                        Rectangle {
                            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 2.3
                            Layout.preferredHeight: Layout.preferredWidth
                            radius:                 ScreenTools.defaultFontPixelHeight * 0.65
                            color:                  qgcPal.windowInset
                            border.color:           object.linkActive ? "transparent" : qgcPal.glassBorder
                            gradient:               object.linkActive ? activeGradient : null

                            AccentGradient { id: activeGradient }

                            QGCColoredImage {
                                anchors.centerIn:   parent
                                width:              parent.width * 0.5
                                height:             width
                                sourceSize.height:  height
                                source:             _root._linkIcon(object.linkType)
                                color:              object.linkActive ? qgcPal.accentText : qgcPal.textPrimary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth:   true
                            spacing:            0

                            QGCLabel {
                                Layout.fillWidth:   true
                                text:               object.name
                                font.weight:        Font.DemiBold
                                elide:              Text.ElideRight
                            }

                            QGCLabel {
                                Layout.fillWidth:   true
                                text:               _linkManager.linkTypeStrings[object.linkType] + (object.highLatency ? " · " + qsTr("High latency") : "")
                                color:              qgcPal.textTertiary
                                font.pointSize:     ScreenTools.smallFontPointSize
                                elide:              Text.ElideRight
                            }
                        }

                        Rectangle {
                            Layout.preferredHeight: statusRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.4
                            Layout.preferredWidth:  statusRow.implicitWidth + ScreenTools.defaultFontPixelHeight * 0.9
                            radius:                 height / 2
                            color:                  qgcPal.windowPanel
                            border.color:           object.linkActive ? qgcPal.colorGreen : qgcPal.borderSubtle

                            RowLayout {
                                id:                 statusRow
                                anchors.centerIn:   parent
                                spacing:            ScreenTools.defaultFontPixelWidth * 0.5

                                Rectangle {
                                    Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 0.4
                                    Layout.preferredHeight: Layout.preferredWidth
                                    radius:                 width / 2
                                    color:                  qgcPal.colorGreen
                                    visible:                object.linkActive
                                }

                                QGCLabel {
                                    text:           object.linkActive ? qsTr("Connected") : qsTr("Idle")
                                    color:          object.linkActive ? qgcPal.colorGreen : qgcPal.textSecondary
                                    font.pointSize: ScreenTools.smallFontPointSize
                                }
                            }
                        }
                    }

                    QGCLabel {
                        Layout.fillWidth:   true
                        text:               object.autoConnect ? qsTr("Connects automatically on start") : qsTr("Connect manually")
                        color:              qgcPal.textSecondary
                        font.pointSize:     ScreenTools.smallFontPointSize
                        elide:              Text.ElideRight
                    }

                    RowLayout {
                        Layout.fillWidth:   true
                        spacing:            ScreenTools.defaultFontPixelWidth * 0.75

                        QGCButton {
                            Layout.fillWidth:   true
                            text:               object.linkActive ? qsTr("Disconnect") : qsTr("Connect")
                            primary:            !object.linkActive
                            onClicked: {
                                if (object.linkActive) {
                                    _linkManager.disconnectLinkConfiguration(object)
                                } else {
                                    _linkManager.createConnectedLink(object)
                                }
                            }
                        }

                        QGCButton {
                            iconSource:     "/res/pencil.svg"
                            enabled:        !object.link
                            onClicked: {
                                var editingConfig = _linkManager.startConfigurationEditing(object)
                                linkDialogFactory.open({ editingConfig: editingConfig, originalConfig: object })
                            }

                            ToolTip.visible:    hovered
                            ToolTip.delay:      500
                            ToolTip.text:       qsTr("Edit")
                        }

                        QGCButton {
                            iconSource: "/res/TrashDelete.svg"
                            onClicked:  QGroundControl.showMessageDialog(
                                            _root,
                                            qsTr("Delete Link"),
                                            qsTr("Are you sure you want to delete '%1'?").arg(object.name),
                                            Dialog.Ok | Dialog.Cancel,
                                            function () {
                                                _linkManager.removeConfiguration(object)
                                            })

                            ToolTip.visible:    hovered
                            ToolTip.delay:      500
                            ToolTip.text:       qsTr("Delete")
                        }
                    }
                }
            }
        }

        // Dashed outline drawn by a Canvas, since a Rectangle border cannot be dashed
        AbstractButton {
            id:                     addCard
            objectName:             "linkCard_add"
            Layout.fillWidth:       true
            Layout.preferredWidth:  _root._cardMinWidth
            Layout.maximumWidth:    cardGrid._cardWidth
            Layout.alignment:       Qt.AlignTop
            implicitHeight:         ScreenTools.defaultFontPixelHeight * 8
            hoverEnabled:           !ScreenTools.isMobile
            text:                   qsTr("Add a link")

            background: Canvas {
                id:             addOutline
                onWidthChanged:     requestPaint()
                onHeightChanged:    requestPaint()
                // A paint asked for before the canvas is ready is dropped
                onAvailableChanged: if (available) requestPaint()

                Connections {
                    target: addCard
                    function onHoveredChanged() { addOutline.requestPaint() }
                }

                onPaint: {
                    var ctx = getContext("2d")
                    var r = ScreenTools.defaultFontPixelHeight * 0.9
                    ctx.reset()
                    if (width < r * 2 || height < r * 2) {
                        return
                    }
                    ctx.strokeStyle = addCard.hovered ? qgcPal.accent : qgcPal.textTertiary
                    ctx.lineWidth = 1.5
                    ctx.setLineDash([4, 4])
                    ctx.beginPath()
                    ctx.roundedRect(1, 1, width - 2, height - 2, r, r)
                    ctx.stroke()
                }
            }

            contentItem: ColumnLayout {
                spacing: ScreenTools.defaultFontPixelHeight * 0.5

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.alignment:       Qt.AlignHCenter
                    Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 2.6
                    Layout.preferredHeight: Layout.preferredWidth
                    radius:                 ScreenTools.defaultFontPixelHeight * 0.75
                    gradient:               AccentGradient { }

                    QGCColoredImage {
                        anchors.centerIn:   parent
                        width:              parent.width * 0.45
                        height:             width
                        sourceSize.height:  height
                        source:             "/qmlimages/SetPlus.svg"
                        color:              qgcPal.accentText
                    }
                }

                QGCLabel {
                    Layout.alignment:   Qt.AlignHCenter
                    text:               addCard.text
                    font.weight:        Font.DemiBold
                }

                QGCLabel {
                    Layout.fillWidth:       true
                    text:                   qsTr("Serial, UDP, TCP, Bluetooth or log replay")
                    color:                  qgcPal.textTertiary
                    font.pointSize:         ScreenTools.smallFontPointSize
                    horizontalAlignment:    Text.AlignHCenter
                    wrapMode:               Text.WordWrap
                }

                Item { Layout.fillHeight: true }
            }

            onClicked: _root._addLink()
        }
    }

    QGCPalette { id: qgcPal }

    QGCPopupDialogFactory {
        id: linkDialogFactory

        dialogComponent: linkDialogComponent
    }

    Component {
        id: linkDialogComponent

        QGCPopupDialog {
            title:                  originalConfig ? qsTr("Edit Link") : qsTr("Add New Link")
            buttons:                Dialog.Save | Dialog.Cancel
            acceptButtonEnabled:    nameField.text !== ""

            property var originalConfig
            property var editingConfig

            onAccepted: {
                linkSettingsLoader.item.saveSettings()
                editingConfig.name = nameField.text
                if (originalConfig) {
                    _linkManager.endConfigurationEditing(originalConfig, editingConfig)
                } else {
                    editingConfig.dynamic = false
                    _linkManager.endCreateConfiguration(editingConfig)
                }
            }

            onRejected: _linkManager.cancelConfigurationEditing(editingConfig)

            ColumnLayout {
                spacing: ScreenTools.defaultFontPixelHeight / 2

                RowLayout {
                    Layout.fillWidth:   true
                    spacing:            ScreenTools.defaultFontPixelWidth

                    QGCLabel { text: qsTr("Name") }
                    QGCTextField {
                        id:                 nameField
                        Layout.fillWidth:   true
                        text:               editingConfig.name
                        placeholderText:    qsTr("Enter name")
                    }
                }

                QGCCheckBoxSlider {
                    Layout.fillWidth:   true
                    text:               qsTr("Automatically Connect on Start")
                    checked:            editingConfig.autoConnect
                    onCheckedChanged:   editingConfig.autoConnect = checked
                }

                QGCCheckBoxSlider {
                    Layout.fillWidth:   true
                    text:               qsTr("High Latency")
                    checked:            editingConfig.highLatency
                    onCheckedChanged:   editingConfig.highLatency = checked
                }

                LabelledComboBox {
                    label:                  qsTr("Type")
                    enabled:                originalConfig == null
                    model:                  _linkManager.linkTypeStrings
                    Component.onCompleted:  comboBox.currentIndex = editingConfig.linkType

                    onActivated: (index) => {
                        if (index !== editingConfig.linkType) {
                            var name = nameField.text
                            editingConfig = _linkManager.createConfiguration(index, name)
                        }
                    }
                }

                Loader {
                    id:     linkSettingsLoader
                    source: editingConfig && editingConfig.settingsURL ? editingConfig.settingsURL : ""
                    asynchronous: true

                    property var subEditConfig:         editingConfig
                    property int _firstColumnWidth:     ScreenTools.defaultFontPixelWidth * 12
                    property int _secondColumnWidth:    ScreenTools.defaultFontPixelWidth * 30
                    property int _rowSpacing:           ScreenTools.defaultFontPixelHeight / 2
                    property int _colSpacing:           ScreenTools.defaultFontPixelWidth / 2

                    onStatusChanged: {
                        if (status === Loader.Error) {
                            console.warn("Failed to load link settings page:", source)
                        }
                    }
                }
            }
        }
    }
}
