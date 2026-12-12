import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia

import QGroundControl
import QGroundControl.Controls

/// A video recording played in step with a replayed telemetry log: the video is at the log's time, from when the
/// recording started (its name) plus an offset the user can adjust. Movable by its title bar.
Rectangle {
    id: control

    required property var controller    ///< LogReplayLinkController
    property string videoFile           ///< path of the recording, "" for none

    property int    offsetMSecs: 0
    readonly property real _videoStartMSecs: videoFile !== "" ? controller.videoStartMSecs(videoFile) : 0
    readonly property real _targetMSecs: controller.logTimeMSecs - _videoStartMSecs + offsetMSecs
    readonly property bool _beforeVideo: _targetMSecs < 0
    readonly property bool _afterVideo: player.duration > 0 && _targetMSecs > player.duration
    readonly property real _margins: ScreenTools.defaultFontPixelWidth

    signal closeRequested()

    // An offset set for one recording does not belong to the next
    onVideoFileChanged: offsetMSecs = 0

    // Each part is percent-encoded, so names with '#', '%' or '?' still load; drive letters keep their ':'
    function _fileUrl(path) {
        if (path === "") {
            return ""
        }
        const encoded = path.replace(/\\/g, "/").split("/").map(part => encodeURIComponent(part).replace(/%3A/g, ":")).join("/")
        return "file:" + (encoded.startsWith("/") ? "" : "///") + encoded
    }

    function _formatOffset(msecs) {
        return (msecs > 0 ? "+" : msecs < 0 ? "−" : "") + (Math.abs(msecs) / 1000).toFixed(1) + " s"
    }

    function _sync() {
        if (videoFile === "" || controller.logStartMSecs <= 0) {
            return
        }
        if (_beforeVideo || _afterVideo) {
            if (player.playbackState === MediaPlayer.PlayingState) {
                player.pause()
            }
            return
        }
        // A replay at speed drifts further between checks before it is worth a seek
        if (Math.abs(player.position - _targetMSecs) > 700 * Math.max(1, controller.playbackSpeed)) {
            player.position = _targetMSecs
        }
        if (controller.isPlaying && player.playbackState !== MediaPlayer.PlayingState) {
            player.play()
        } else if (!controller.isPlaying && player.playbackState === MediaPlayer.PlayingState) {
            player.pause()
            player.position = _targetMSecs
        }
    }

    width:          ScreenTools.defaultFontPixelHeight * 26
    height:         titleRow.height + videoArea.height + offsetRow.height + _margins * 4
    radius:         ScreenTools.defaultFontPixelHeight / 2
    color:          qgcPal.windowPanel
    border.color:   qgcPal.borderSubtle

    QGCPalette { id: qgcPal }

    MediaPlayer {
        id:             player
        source:         control._fileUrl(control.videoFile)
        videoOutput:    videoOutput
        playbackRate:   Math.max(0.1, control.controller.playbackSpeed)
        // Paused at the log's time, so the first frame shows before the replay plays
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.LoadedMedia) {
                pause()
                control._sync()
            }
        }
    }

    Timer {
        interval:   250
        repeat:     true
        running:    control.visible && control.videoFile !== ""
        onTriggered: control._sync()
    }

    RowLayout {
        id:                 titleRow
        anchors.left:       parent.left
        anchors.right:      parent.right
        anchors.top:        parent.top
        anchors.margins:    control._margins
        spacing:            control._margins

        QGCLabel {
            Layout.fillWidth:   true
            text:               control.videoFile.split(/[\\/]/).pop()
            elide:              Text.ElideMiddle
            font.pointSize:     ScreenTools.smallFontPointSize
        }

        QGCButton {
            objectName: "logReplayVideoClose"
            small:      true
            text:       qsTr("Close")
            onClicked:  control.closeRequested()
        }

        DragHandler {
            target:     control
            xAxis.minimum: 0
            xAxis.maximum: control.parent ? control.parent.width - control.width : 0
            yAxis.minimum: 0
            yAxis.maximum: control.parent ? control.parent.height - control.height : 0
        }
    }

    Rectangle {
        id:                 videoArea
        anchors.left:       parent.left
        anchors.right:      parent.right
        anchors.top:        titleRow.bottom
        anchors.margins:    control._margins
        height:             width * 9 / 16
        color:              "black"

        VideoOutput {
            id:             videoOutput
            anchors.fill:   parent
            fillMode:       VideoOutput.PreserveAspectFit
        }

        QGCLabel {
            anchors.centerIn:   parent
            visible:            control._beforeVideo || control._afterVideo || player.error !== MediaPlayer.NoError
            color:              "white"
            text: {
                if (player.error !== MediaPlayer.NoError) {
                    return player.errorString
                }
                if (control._beforeVideo) {
                    return qsTr("The video starts in %1 s").arg(Math.ceil(-control._targetMSecs / 1000))
                }
                return qsTr("The video has ended")
            }
        }
    }

    RowLayout {
        id:                 offsetRow
        anchors.left:       parent.left
        anchors.right:      parent.right
        anchors.top:        videoArea.bottom
        anchors.margins:    control._margins
        spacing:            control._margins / 2

        QGCLabel {
            Layout.fillWidth:   true
            text:               qsTr("Video offset %1").arg(control._formatOffset(control.offsetMSecs))
            font.pointSize:     ScreenTools.smallFontPointSize
        }

        QGCButton {
            small:      true
            text:       qsTr("−1 s")
            onClicked:  control.offsetMSecs -= 1000
        }

        QGCButton {
            small:      true
            text:       qsTr("+1 s")
            onClicked:  control.offsetMSecs += 1000
        }

        QGCButton {
            small:      true
            text:       qsTr("Reset")
            enabled:    control.offsetMSecs !== 0
            onClicked:  control.offsetMSecs = 0
        }
    }
}
