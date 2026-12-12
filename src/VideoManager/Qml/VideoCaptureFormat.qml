pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// The format a capture card or USB camera is asked to send, in two steps: the resolution and frame rate, then the pixel
// format of that mode, as the uvcCameraFormat setting stores them together ("1920x1080 60 fps YUYV"). Auto lets Qt
// choose.
ColumnLayout {
    id: root

    readonly property var _fact: QGroundControl.settingsManager.videoSettings.uvcCameraFormat
    // The formats the camera offers, best first, each split into its mode and its pixel format
    readonly property var _formats: root._fact.enumValues.map(root._parse).filter(format => format !== null)
    readonly property var _modes: {
        let modes = []
        for (const format of root._formats) {
            if (!modes.some(mode => mode.key === format.mode)) {
                modes.push({ key: format.mode, width: format.width, height: format.height, fps: format.fps })
            }
        }
        return modes
    }
    readonly property var _current: root._parse(root._fact.rawValue)
    readonly property var _currentPixelFormats: root._current
                                                ? root._formats.filter(format => format.mode === root._current.mode)
                                                : []

    // "1920x1080 59.94 fps YUYV" as its parts; null for Auto or anything else
    function _parse(name) {
        const match = /^(\d+)x(\d+) ([\d.]+) fps (.+)$/.exec(name)
        if (!match) {
            return null
        }
        return { name: name, width: Number(match[1]), height: Number(match[2]), fps: Number(match[3]), pixel: match[4],
                 mode: match[1] + "x" + match[2] + "@" + match[3] }
    }

    function _modeLabel(mode) {
        const lines = mode.height >= 2160 ? "4K" : (mode.height + "p")
        // Two modes of the same height and rate, as 640x480 and 720x480, keep their widths apart
        const ambiguous = root._modes.filter(other => other.height === mode.height && other.fps === mode.fps).length > 1
        return (ambiguous ? mode.width + "×" + mode.height + " " : lines) + mode.fps
    }

    // Uncompressed pixel formats are sent as they are: lowest latency, most USB bandwidth
    function _uncompressed(pixel) {
        return pixel !== "MJPEG" && pixel !== "H264" && pixel !== "H265"
    }

    function _chooseMode(mode) {
        const formats = root._formats.filter(format => format.mode === mode.key)
        if (formats.length === 0) {
            return
        }
        // The pixel format in use, where the mode offers it, else the first
        const keep = root._current ? formats.find(format => format.pixel === root._current.pixel) : undefined
        root._fact.rawValue = (keep ? keep : formats[0]).name
    }

    spacing: ScreenTools.defaultFontPixelHeight * 0.6

    QGCPalette { id: qgcPal; colorGroupEnabled: root.enabled }

    QGCLabel {
        text:           qsTr("Resolution and frame rate")
        font.weight:    Font.Medium
    }

    Flow {
        Layout.fillWidth:       true
        // The chips wrap: a flow's implicit width would be all of them on one line
        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 20
        spacing:                ScreenTools.defaultFontPixelWidth * 0.6

        FormatChip {
            objectName: "videoCaptureMode_auto"
            text:       qsTr("Auto")
            checked:    root._current === null
            onClicked:  root._fact.rawValue = ""
        }

        Repeater {
            model: root._modes

            FormatChip {
                required property var modelData

                text:       root._modeLabel(modelData)
                checked:    root._current !== null && root._current.mode === modelData.key
                onClicked:  root._chooseMode(modelData)
            }
        }
    }

    QGCLabel {
        Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.3
        text:               qsTr("Pixel format")
        font.weight:        Font.Medium
        visible:            root._currentPixelFormats.length > 0
    }

    Flow {
        Layout.fillWidth:       true
        // The chips wrap: a flow's implicit width would be all of them on one line
        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 20
        spacing:                ScreenTools.defaultFontPixelWidth * 0.6
        visible:            root._currentPixelFormats.length > 0

        Repeater {
            model: root._currentPixelFormats

            FormatChip {
                required property var modelData

                text:       modelData.pixel
                detail:     root._uncompressed(modelData.pixel) ? qsTr("uncompressed") : qsTr("compressed")
                checked:    root._current !== null && root._current.name === modelData.name
                onClicked:  root._fact.rawValue = modelData.name
            }
        }
    }

    QGCLabel {
        Layout.fillWidth:   true
        text:               qsTr("Uncompressed formats show each frame sooner but need a USB 3 port at high resolutions. If the picture stutters or drops frames, choose a compressed format or a lower frame rate.")
        color:              qgcPal.textTertiary
        font.pointSize:     ScreenTools.smallFontPointSize
        wrapMode:           Text.WordWrap
        visible:            root._currentPixelFormats.length > 0
    }

    QGCLabel {
        Layout.fillWidth:   true
        text:               qsTr("The formats appear once the device is running.")
        color:              qgcPal.textTertiary
        font.pointSize:     ScreenTools.smallFontPointSize
        wrapMode:           Text.WordWrap
        visible:            root._modes.length === 0
    }

    component FormatChip: AbstractButton {
        id: chip

        property string detail

        implicitWidth:  chipRow.implicitWidth + ScreenTools.defaultFontPixelHeight
        implicitHeight: ScreenTools.defaultFontPixelHeight * 1.9
        hoverEnabled:   !ScreenTools.isMobile

        background: Rectangle {
            radius:         ScreenTools.defaultFontPixelHeight * 0.5
            color:          chip.checked ? Qt.alpha(qgcPal.accent, 0.16) : (chip.hovered ? qgcPal.windowCard : qgcPal.windowPanel)
            border.color:   chip.checked ? qgcPal.accent : qgcPal.glassBorder
        }

        contentItem: Item {
            Row {
                id:                 chipRow
                anchors.centerIn:   parent
                spacing:            ScreenTools.defaultFontPixelWidth * 0.5

                QGCLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    text:                   chip.text
                    color:                  chip.checked ? qgcPal.textPrimary : qgcPal.textSecondary
                    font.family:            ScreenTools.numericFontFamily
                    font.weight:            Font.DemiBold
                    font.pointSize:         ScreenTools.smallFontPointSize
                }

                QGCLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    text:                   chip.detail
                    color:                  qgcPal.textTertiary
                    font.pointSize:         ScreenTools.smallFontPointSize * 0.9
                    visible:                text !== ""
                }
            }
        }
    }
}
