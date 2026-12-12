pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// The capture card or USB camera's picture while its settings are open, with its signal and what it measures. The
// picture moves here from the main view while the preview is shown, and goes back when it closes.
ColumnLayout {
    id: root

    readonly property VideoManager _videoManager: QGroundControl.videoManager
    readonly property VideoStreamController _source: root._videoManager.mainSource
    readonly property bool _running: root._videoManager.isUvc
    readonly property var _stats: root._source.stats

    function _uptimeText(ms) {
        const seconds = Math.floor(ms / 1000)
        const minutes = Math.floor(seconds / 60)
        return minutes > 0 ? qsTr("%1 min").arg(minutes) : qsTr("%1 s").arg(seconds)
    }

    spacing: ScreenTools.defaultFontPixelHeight * 0.6

    QGCPalette { id: qgcPal; colorGroupEnabled: root.enabled }

    Rectangle {
        Layout.fillWidth:       true
        Layout.maximumWidth:    ScreenTools.defaultFontPixelHeight * 34
        Layout.preferredHeight: width * 9 / 16
        radius:                 ScreenTools.defaultFontPixelHeight * 0.8
        color:                  "black"
        border.color:           qgcPal.glassBorder
        clip:                   true

        Loader {
            anchors.fill:       parent
            anchors.margins:    1
            active:             root._running && root.visible

            sourceComponent: VideoStreamOutput {
                objectName: "videoCapturePreviewOutput"
                stream:     root._source
            }
        }

        VideoStatusLabel {
            anchors.centerIn:   parent
            text:               !root._running ? qsTr("CHOOSE A DEVICE ABOVE")
                                               : (root._source.noSignal ? qsTr("NO SIGNAL - CHECK THE VIDEO INPUT")
                                                                        : qsTr("STARTING"))
            visible:            !root._running || root._source.noSignal || !root._source.decoding
        }

        Row {
            anchors.left:       parent.left
            anchors.top:        parent.top
            anchors.margins:    ScreenTools.defaultFontPixelHeight * 0.5
            spacing:            ScreenTools.defaultFontPixelWidth * 0.6
            visible:            root._running && root._source.decoding

            PreviewChip { text: root._source.displayName }
            PreviewChip {
                text: root._source.videoSize.width + "×" + root._source.videoSize.height
                      + (root._stats.valid && root._stats.fps > 0 ? " · " + root._stats.fps.toFixed(1) : "")
                numeric: true
            }
        }
    }

    GridLayout {
        Layout.fillWidth:   true
        columns:            4
        columnSpacing:      ScreenTools.defaultFontPixelWidth
        rowSpacing:         columnSpacing
        visible:            root._running

        StatBox { label: qsTr("Frame rate"); value: root._stats.valid ? root._stats.fps.toFixed(1) : "—"; unit: qsTr("fps") }
        StatBox { label: qsTr("Dropped"); value: root._stats.valid && root._stats.framesDropped >= 0 ? root._stats.framesDropped : "—" }
        StatBox { label: qsTr("Format"); value: root._stats.valid && root._stats.codec !== "" ? root._stats.codec : "—" }
        StatBox { label: qsTr("Running"); value: root._stats.valid ? root._uptimeText(root._stats.uptimeMs) : "—" }
    }

    component PreviewChip: Rectangle {
        id: chip

        property alias text: chipLabel.text
        property bool numeric: false

        width:          chipLabel.implicitWidth + ScreenTools.defaultFontPixelHeight
        height:         chipLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.4
        radius:         height / 2
        color:          Qt.rgba(0.04, 0.05, 0.07, 0.62)
        border.color:   Qt.alpha("white", 0.12)

        QGCLabel {
            id:                 chipLabel
            anchors.centerIn:   parent
            color:              "white"
            font.family:        chip.numeric ? ScreenTools.numericFontFamily : ScreenTools.normalFontFamily
            font.pointSize:     ScreenTools.smallFontPointSize
            font.weight:        Font.DemiBold
        }
    }

    component StatBox: Rectangle {
        id: box

        property string label
        property var    value
        property string unit

        Layout.fillWidth:   true
        implicitHeight:     boxColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.7
        radius:             ScreenTools.defaultFontPixelHeight * 0.55
        color:              qgcPal.windowCard
        border.color:       qgcPal.borderSubtle

        Column {
            id:                 boxColumn
            anchors.left:       parent.left
            anchors.right:      parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: ScreenTools.defaultFontPixelWidth

            QGCLabel {
                text:           box.label
                color:          qgcPal.textTertiary
                font.pointSize: ScreenTools.smallFontPointSize * 0.9
            }

            QGCLabel {
                width:          parent.width - ScreenTools.defaultFontPixelWidth
                text:           box.value + (box.unit !== "" && box.value !== "—" ? " " + box.unit : "")
                font.family:    ScreenTools.numericFontFamily
                font.weight:    Font.DemiBold
                elide:          Text.ElideRight
            }
        }
    }
}
