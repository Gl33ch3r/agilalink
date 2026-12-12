pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// The capture cards and USB cameras the video source can be, as cards: each with whether it is plugged in and, for the
// one in use, its signal and what it sends. The list follows devices being plugged in and out.
ColumnLayout {
    id: root

    readonly property VideoSettings _settings: QGroundControl.settingsManager.videoSettings
    readonly property VideoManager _videoManager: QGroundControl.videoManager
    readonly property VideoStreamController _source: root._videoManager.mainSource
    readonly property var _devices: root._settings.videoSource.enumValues.filter(value => root._settings.isCameraSource(value))

    spacing: ScreenTools.defaultFontPixelHeight * 0.5

    QGCPalette { id: qgcPal; colorGroupEnabled: root.enabled }

    QGCLabel {
        Layout.fillWidth:   true
        text:               qsTr("No capture card or USB camera is plugged in. One appears here as soon as it is.")
        color:              qgcPal.textSecondary
        wrapMode:           Text.WordWrap
        visible:            root._devices.length === 0
    }

    Repeater {
        model: root._devices

        AbstractButton {
            id: device

            required property string modelData

            readonly property bool _selected: root._settings.videoSource.rawValue === device.modelData
            readonly property bool _attached: root._settings.cameraAttached(device.modelData)
            readonly property bool _live: device._selected && root._videoManager.isUvc
            readonly property string _detail: {
                if (device._live && root._source.decoding) {
                    const size = root._source.videoSize
                    const stats = root._source.stats
                    let parts = [size.width + "×" + size.height]
                    if (stats.valid && stats.fps > 0) {
                        parts.push(stats.fps.toFixed(1) + " fps")
                    }
                    if (stats.valid && stats.codec !== "") {
                        parts.push(stats.codec)
                    }
                    return parts.join(" · ")
                }
                return device._attached ? qsTr("Plugged in") : qsTr("Not connected")
            }

            objectName:         "videoCaptureDevice_" + device.modelData
            Layout.fillWidth:   true
            implicitHeight:     deviceRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.1
            hoverEnabled:       !ScreenTools.isMobile
            checked:            device._selected

            background: Rectangle {
                radius:         ScreenTools.defaultFontPixelHeight * 0.85
                color:          device.checked ? qgcPal.windowInset : (device.hovered ? qgcPal.windowCard : qgcPal.windowPanel)
                border.color:   device.checked ? qgcPal.accent : qgcPal.glassBorder
            }

            contentItem: RowLayout {
                id:         deviceRow
                spacing:    ScreenTools.defaultFontPixelWidth * 1.4

                Rectangle {
                    Layout.leftMargin:      ScreenTools.defaultFontPixelWidth
                    Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 4.4
                    Layout.preferredHeight: Layout.preferredWidth * 9 / 16
                    radius:                 ScreenTools.defaultFontPixelHeight * 0.45
                    color:                  qgcPal.windowCard
                    border.color:           qgcPal.borderSubtle

                    QGCColoredImage {
                        anchors.centerIn:   parent
                        width:              ScreenTools.defaultFontPixelHeight * 1.2
                        height:             width
                        sourceSize.height:  height
                        source:             device._live && root._source.noSignal ? "/qmlimages/VideoNoSignal.svg"
                                                                                  : "/qmlimages/VideoHdmi.svg"
                        color:              device._attached ? qgcPal.textPrimary : qgcPal.textTertiary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth:   true
                    spacing:            0

                    QGCLabel {
                        Layout.fillWidth:   true
                        text:               device.modelData
                        font.weight:        Font.DemiBold
                        elide:              Text.ElideRight
                    }

                    QGCLabel {
                        Layout.fillWidth:   true
                        text:               device._detail
                        color:              qgcPal.textTertiary
                        font.family:        ScreenTools.numericFontFamily
                        font.pointSize:     ScreenTools.smallFontPointSize
                        elide:              Text.ElideRight
                    }
                }

                StatusPill {
                    Layout.rightMargin: ScreenTools.defaultFontPixelWidth
                    visible:            device._selected || !device._attached
                    text: {
                        if (!device._attached) {
                            return qsTr("Unplugged")
                        }
                        if (!device._live) {
                            return qsTr("Starting")
                        }
                        if (root._source.noSignal) {
                            return qsTr("No signal")
                        }
                        return root._source.decoding ? qsTr("Signal") : qsTr("Starting")
                    }
                    tone: (!device._attached || !device._live) ? "muted"
                                                                 : (root._source.noSignal ? "warning"
                                                                                          : (root._source.decoding ? "ok" : "muted"))
                }
            }

            onClicked: {
                if (!device._selected) {
                    root._settings.videoSource.rawValue = device.modelData
                }
            }
        }
    }

    component StatusPill: Rectangle {
        id: pill

        property string text
        property string tone: "muted"   ///< "ok", "warning" or "muted"

        readonly property color _toneColor: pill.tone === "ok" ? qgcPal.colorGreen
                                                               : (pill.tone === "warning" ? qgcPal.colorOrange : qgcPal.textSecondary)

        implicitWidth:  pillRow.implicitWidth + ScreenTools.defaultFontPixelHeight * 0.9
        implicitHeight: pillRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.4
        radius:         height / 2
        color:          Qt.alpha(pill._toneColor, 0.12)
        border.color:   Qt.alpha(pill._toneColor, 0.3)

        Row {
            id:                 pillRow
            anchors.centerIn:   parent
            spacing:            ScreenTools.defaultFontPixelWidth * 0.5

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width:                  ScreenTools.defaultFontPixelHeight * 0.4
                height:                 width
                radius:                 width / 2
                color:                  pill._toneColor
                visible:                pill.tone !== "muted"
            }

            QGCLabel {
                text:           pill.text
                color:          pill._toneColor
                font.pointSize: ScreenTools.smallFontPointSize
                font.weight:    Font.DemiBold
            }
        }
    }
}
