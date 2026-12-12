pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls

import QGroundControl
import QGroundControl.Controls

// The video of the primary stream or the UVC camera, fitted to the view, with grid lines, the telemetry overlay and the
// thermal stream. Where it is asked to, it shows the other video sources in tiles along its top, and takes the presses
// on the video: it reports clicks and drags, and toggles full screen on a double-click. Two fingers zoom the camera.
Item {
    id: root

    property bool useSmallFont: true
    /// Height covered at the top of the view, which the thermal picture-in-picture and the tiles stay below.
    property real thermalPipTopInset: 0
    /// Whether the other video sources are shown in tiles: for a view with room for them, not a picture-in-picture.
    property bool showTiles: false
    /// Width covered at the right of the view, which the tiles stay clear of.
    property real tilesRightInset: 0
    /// Height covered at the bottom of the view, which a column or grid of tiles and the video controls stay above.
    property real tilesBottomInset: 0
    /// Whether the tiles give their sources up once hidden for long: not while other tiles are shown in their place.
    property bool releaseTilesWhenHidden: true
    /// Shows the source, its stats, the recording time and the photo, record, grid and full screen controls: for a
    /// view with room for them.
    property bool showControls: false
    /// Labels the video as a tile, with its kind, name, stats and recording time: for the picture-in-picture.
    property bool showPipLabels: false
    /// The camera whose thermal mode the view follows and whose zoom two fingers step: the active vehicle's current
    /// camera by default. Any object with the camera properties the view reads will do, as the tests' stand-ins.
    property var camera: root._activeVehicle && root._activeVehicle.cameraManager
                         ? root._activeVehicle.cameraManager.currentCameraInstance : null
    /// The manager whose video the view shows.
    property VideoManager videoManager: QGroundControl.videoManager
    /// Whether the video is shown: the picture, or why there is none, and the tiles. Presses and pinches are taken
    /// either way.
    property bool showVideo: true
    /// Whether the view takes the presses on the video, for clicks, drags and double-clicks. A press on a tile is the
    /// tile's.
    property bool interactive: false

    /// Size of the video fitted to the view: larger than the view where the fit mode crops, smaller where it doesn't.
    readonly property real videoWidth: {
        if (root._ar > 0) {
            if (root._isModeFitHeight
                    || (root._isModeFill && (root.width / root.height < root._ar))
                    || (root._isModeNoCrop && (root.width / root.height > root._ar))) {
                // This return value has different implications depending on the mode
                // For FIT_HEIGHT and FILL
                //    makes so the video width will be larger than (or equal to) the screen width
                // For NO_CROP Mode
                //    makes so the video width will be smaller than (or equal to) the screen width
                return root.height * root._ar
            }
        }
        return root.width
    }
    readonly property real videoHeight: {
        if (root._ar > 0) {
            if (root._isModeFitWidth
                    || (root._isModeFill && (root.width / root.height > root._ar))
                    || (root._isModeNoCrop && (root.width / root.height < root._ar))) {
                // This return value has different implications depending on the mode
                // For FIT_WIDTH and FILL
                //    makes so the video height will be larger than (or equal to) the screen height
                // For NO_CROP Mode
                //    makes so the video height will be smaller than (or equal to) the screen height
                return root.width * (1 / root._ar)
            }
        }
        return root.height
    }

    readonly property VideoSettings _videoSettings: QGroundControl.settingsManager.videoSettings
    readonly property Vehicle _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
    readonly property VideoStreamController _mainSource: root.videoManager.mainSource
    // A lost stream's last frame stays up, under a notice, while it reconnects.
    readonly property bool _streamLost: root._mainSource.reconnecting
    readonly property bool _hasPicture: root._mainSource.decoding || root._streamLost
    // The ratio of the picture shown: the one forced for the stream, else the video's own, known once its first frame
    // sets the output's implicit size. Until then the video fills the view.
    readonly property real _ar: mainOutput.aspectRatio
    readonly property int _fitMode: root._videoSettings.videoFit.rawValue
    readonly property bool _isModeFitWidth: root._fitMode === VideoSettings.VideoFitWidth
    readonly property bool _isModeFitHeight: root._fitMode === VideoSettings.VideoFitHeight
    readonly property bool _isModeFill: root._fitMode === VideoSettings.VideoFitFill
    readonly property bool _isModeNoCrop: root._fitMode === VideoSettings.VideoFitNoCrop
    // The output fills the view, and crops the video to it where the fitted video is larger.
    readonly property real _viewAr: root.width / root.height
    readonly property bool _cropsVideo: root._isModeFill
                                        || ((root._ar > 0)
                                            && ((root._isModeFitWidth && (root._viewAr > root._ar))
                                                || (root._isModeFitHeight && (root._viewAr < root._ar))))
    readonly property real _tilesMargin: ScreenTools.defaultFontPixelHeight * 0.5
    readonly property bool _tilesInColumn: root._videoSettings.videoTileLayout.rawValue !== VideoSettings.TileLayoutRow
    readonly property real _controlsMargin: ScreenTools.defaultFontPixelHeight * 0.75
    readonly property string _mainStatsText: {
        const stats = root._mainSource.stats
        const size = root._mainSource.videoSize
        let parts = []
        if (size.height > 0) {
            parts.push(size.width + "×" + size.height)
        }
        if (stats.valid && stats.fps > 0) {
            parts.push(stats.fps.toFixed(1) + " fps")
        }
        if (stats.valid && stats.latencyMs > 0) {
            parts.push(Math.round(stats.latencyMs) + " ms")
        }
        return parts.join(" · ")
    }
    readonly property string _mainKind: root._mainSource.role === VideoSourceRole.Thermal ? qsTr("Thermal")
                                        : (root._mainSource.role === VideoSourceRole.Camera ? qsTr("USB")
                                           : (root._mainSource.transport.split(/[ /(]/)[0] || qsTr("Stream")))
    readonly property string _recordingText: {
        const ms = root._mainSource.stats.recordingMs
        const seconds = Math.max(0, Math.floor((ms > 0 ? ms : 0) / 1000))
        const minutes = Math.floor(seconds / 60)
        return (minutes < 10 ? "0" : "") + minutes + ":" + ((seconds % 60) < 10 ? "0" : "") + (seconds % 60)
    }
    readonly property bool _thermalPipShown: thermalOverlay.visible && !!root.camera
                                             && root.camera.thermalMode === MavlinkCameraControlInterface.THERMAL_PIP

    /// A click at @p x, @p y, reported once the double-click interval has passed without a second click.
    signal clicked(real x, real y)
    /// A drag began at @p x, @p y, where it was pressed.
    signal dragStarted(real x, real y)
    /// The drag is at @p x, @p y.
    signal dragMoved(real x, real y)
    /// The drag ended at @p x, @p y: where it was released, or where it began once a second finger made it a pinch.
    signal dragEnded(real x, real y)

    /// Whether a tile is at @p x, @p y of the view: a press there is the tile's.
    function tileAt(x, y) {
        return tiles.visible && !!tiles.childAt(x - tiles.x, y - tiles.y)
    }

    // Whether a tile or one of the video's controls is at @p x, @p y: a press there is theirs.
    function _ownedAt(x, y) {
        return root.tileAt(x, y) || (controls.visible && !!controls.childAt(x - controls.x, y - controls.y))
    }

    // The grid lines span the fitted video, beyond the view where it crops.
    clip: true

    // Under the tiles, which take their touches first, and under the mouse area. With one finger down as the mouse
    // area's press, a second one reaches it: the two pinch.
    CameraPinchZoom {
        id:             pinchZoom
        anchors.fill:   parent
        camera:         root.camera
        heldFinger:     Qt.point(mouseArea.mouseX, mouseArea.mouseY)
        heldFingerDown: mouseArea.pressed

        onPinchingChanged: {
            if (pinchZoom.pinching) {
                mouseArea.pinchBegan()
            }
        }
    }

    // The video alone is hidden: a hidden item loses the presses it has, which the mouse area and the pinch keep.
    Item {
        anchors.fill:   parent
        visible:        root.showVideo

        NoVideoPlaceholder {
            anchors.fill:   parent
            useSmallFont:   root.useSmallFont
            videoManager:   root.videoManager
            visible:        !root._hasPicture
        }

        Rectangle {
            anchors.fill:   parent
            color:          "black"
            visible:        root._hasPicture

            VideoStreamOutput {
                id:             mainOutput
                objectName:     "videoViewOutput"
                anchors.fill:   parent
                stream:         root._mainSource
                crop:           root._cropsVideo
            }

            Item {
                id:                 videoContentArea
                width:              root.videoWidth
                height:             root.videoHeight
                anchors.centerIn:   parent

                VideoGridLines {
                    anchors.fill:   parent
                    visible:        root._videoSettings.gridLines.rawValue && !root.videoManager.fullScreen
                }
            }

            // The part of the fitted video that is on screen.
            Item {
                width:              Math.min(root.videoWidth, root.width)
                height:             Math.min(root.videoHeight, root.height)
                anchors.centerIn:   parent

                TelemetryOverlayText {
                    objectName:     "videoTelemetryOverlay"
                    text:           root.videoManager.telemetryOverlayText
                    useSmallFont:   root.useSmallFont
                }
            }

            // Frozen video must not pass for live.
            VideoStatusLabel {
                anchors.centerIn:   parent
                useSmallFont:       root.useSmallFont
                text:               qsTr("VIDEO LOST - RECONNECTING")
                visible:            root._streamLost && !root._mainSource.noSignal
            }

            // A capture card whose input has no signal, over its last frame or black, as the setting asks.
            VideoStatusLabel {
                objectName:         "videoViewNoSignal"
                anchors.centerIn:   parent
                useSmallFont:       root.useSmallFont
                text:               qsTr("NO SIGNAL - CHECK THE VIDEO INPUT")
                visible:            root._mainSource.noSignal
            }

            ThermalVideoOverlay {
                id:             thermalOverlay
                objectName:     "videoViewThermal"
                camera:         root.camera
                pipTopInset:    root.thermalPipTopInset
                videoManager:   root.videoManager
            }
        }

        // A row along the top, right of the thermal picture-in-picture, or in its place: clear of the Fly View's tool
        // strip, as that one is. A column or grid runs down the right, clear of the widgets there.
        VideoTiles {
            id:                 tiles
            objectName:         "videoViewTiles"
            x:                  root._tilesInColumn ? root.width - tiles.width - root.tilesRightInset - root._tilesMargin
                                                    : (root._thermalPipShown ? thermalOverlay.x + thermalOverlay.width + root._tilesMargin
                                                                             : ScreenTools.defaultFontPixelWidth * 12)
            y:                  root.thermalPipTopInset + root._tilesMargin
            maximumWidth:       root._tilesInColumn ? Math.min(root.width / 3, root.width - root.tilesRightInset - (2 * root._tilesMargin))
                                                    : root.width - tiles.x - root.tilesRightInset - root._tilesMargin
            maximumHeight:      root.height - tiles.y - root.tilesBottomInset - controls.height - (3 * root._tilesMargin)
            videoManager:       root.videoManager
            shown:              root.showTiles
            releaseWhenHidden:  root.releaseTilesWhenHidden
        }

        // The source and its stats, the recording time, and the video's controls, at the bottom right
        // Loaded only while shown: its icons need the image provider.
        Loader {
            id:                 controls
            objectName:         "videoViewControls"
            anchors.right:      parent.right
            anchors.bottom:     parent.bottom
            anchors.margins:    root._controlsMargin
            anchors.bottomMargin: root.tilesBottomInset + root._controlsMargin
            active:             root.showControls && root._hasPicture && !root.videoManager.fullScreen

            sourceComponent: Column {
                spacing:            root._tilesMargin

                Row {
                    anchors.right:  parent.right
                    spacing:        root._tilesMargin

                    VideoChip {
                        objectName: "videoViewRecordingChip"
                        text:       qsTr("REC %1").arg(root._recordingText)
                        recording:  true
                        visible:    root.videoManager.recording
                    }

                    VideoChip {
                        text:       root._mainSource.displayName + (root._mainStatsText !== "" ? "  ·  " + root._mainStatsText : "")
                        visible:    root._mainSource.displayName !== ""
                    }
                }

                Rectangle {
                    anchors.right:  parent.right
                    width:          controlRow.width + root._tilesMargin * 2
                    height:         controlRow.height + root._tilesMargin * 2
                    radius:         ScreenTools.defaultFontPixelHeight * 0.8
                    color:          Qt.rgba(0.04, 0.05, 0.07, 0.62)
                    border.color:   Qt.alpha("white", 0.12)

                    Row {
                        id:                 controlRow
                        anchors.centerIn:   parent
                        spacing:            ScreenTools.defaultFontPixelWidth * 0.4

                        VideoControlButton {
                            id:         sourcesButton
                            objectName: "videoViewSourcesButton"
                            iconSource: "/qmlimages/VideoStream.svg"
                            text:       qsTr("Sources")
                            onClicked: {
                                const corner = sourcesButton.mapToItem(root, sourcesButton.width, 0)
                                sourcesPanel.x = Math.max(0, corner.x - sourcesPanel.width)
                                sourcesPanel.y = Math.max(0, corner.y - sourcesPanel.implicitHeight - root._tilesMargin * 2)
                                sourcesPanel.open()
                            }
                        }

                        VideoControlButton {
                            objectName: "videoViewPhotoButton"
                            iconSource: "/qmlimages/VideoPhoto.svg"
                            text:       qsTr("Photo")
                            onClicked:  root.videoManager.grabImage()
                        }

                        VideoControlButton {
                            objectName: "videoViewRecordButton"
                            iconSource: "/qmlimages/VideoRecord.svg"
                            text:       root.videoManager.recording ? qsTr("Stop") : qsTr("Record")
                            recording:  root.videoManager.recording
                            onClicked: {
                                if (root.videoManager.recording) {
                                    root.videoManager.stopRecording()
                                } else {
                                    root.videoManager.startRecording()
                                }
                            }
                        }

                        VideoControlButton {
                            objectName: "videoViewGridButton"
                            iconSource: "/qmlimages/VideoGrid.svg"
                            text:       qsTr("Grid")
                            checked:    root._videoSettings.gridLines.rawValue
                            onClicked:  root._videoSettings.gridLines.rawValue = !root._videoSettings.gridLines.rawValue
                        }

                        VideoControlButton {
                            objectName: "videoViewFullScreenButton"
                            iconSource: "/qmlimages/VideoFullScreen.svg"
                            text:       qsTr("Full screen")
                            onClicked:  root.videoManager.fullScreen = true
                        }
                    }
                }
            }
        }
    }

    component VideoChip: Rectangle {
        id: chip

        property alias text:    chipLabel.text
        property bool recording: false

        width:          chipRow.width + ScreenTools.defaultFontPixelHeight
        height:         chipRow.height + ScreenTools.defaultFontPixelHeight * 0.45
        radius:         height / 2
        color:          chip.recording ? Qt.rgba(0.97, 0.44, 0.44, 0.22) : Qt.rgba(0.04, 0.05, 0.07, 0.62)
        border.color:   chip.recording ? Qt.rgba(0.97, 0.44, 0.44, 0.45) : Qt.alpha("white", 0.12)

        Row {
            id:                 chipRow
            anchors.centerIn:   parent
            spacing:            ScreenTools.defaultFontPixelWidth * 0.6

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width:                  ScreenTools.defaultFontPixelHeight * 0.45
                height:                 width
                radius:                 width / 2
                color:                  "#f87171"
                visible:                chip.recording

                SequentialAnimation on opacity {
                    running:    chip.recording && chip.visible
                    loops:      Animation.Infinite
                    NumberAnimation { to: 0.3; duration: 600 }
                    NumberAnimation { to: 1; duration: 600 }
                }
            }

            QGCLabel {
                id:             chipLabel
                color:          "white"
                font.family:    ScreenTools.numericFontFamily
                font.pointSize: ScreenTools.smallFontPointSize
                font.weight:    Font.DemiBold
            }
        }
    }

    component VideoControlButton: AbstractButton {
        id: control

        property string iconSource
        property bool   recording: false

        height:         ScreenTools.defaultFontPixelHeight * 2.2
        width:          controlContent.implicitWidth + ScreenTools.defaultFontPixelHeight
        hoverEnabled:   !ScreenTools.isMobile
        checkable:      false

        background: Rectangle {
            radius: ScreenTools.defaultFontPixelHeight * 0.55
            color:  control.recording ? Qt.rgba(0.97, 0.44, 0.44, 0.22)
                                      : (control.checked ? Qt.alpha("white", 0.16)
                                                         : (control.hovered ? Qt.alpha("white", 0.08) : "transparent"))
        }

        contentItem: Item {
            Row {
                id:                 controlContent
                anchors.centerIn:   parent
                spacing:            ScreenTools.defaultFontPixelWidth * 0.6

                QGCColoredImage {
                    anchors.verticalCenter: parent.verticalCenter
                    width:                  ScreenTools.defaultFontPixelHeight
                    height:                 width
                    sourceSize.height:      height
                    source:                 control.iconSource
                    color:                  control.recording ? "#f87171" : "white"
                }

                QGCLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    text:                   control.text
                    color:                  control.recording ? "#fecaca" : "white"
                    font.weight:            Font.DemiBold
                    font.pointSize:         ScreenTools.smallFontPointSize
                }
            }
        }
    }

    // The picture-in-picture as a tile: its kind and the recording time along the top, clear of the corner buttons,
    // and its name and stats along the bottom
    Loader {
        anchors.fill:   parent
        active:         root.showPipLabels && root.showVideo && root._hasPicture

        sourceComponent: Item {
            Row {
                anchors.horizontalCenter:   parent.horizontalCenter
                anchors.top:                parent.top
                anchors.topMargin:          root._tilesMargin
                spacing:                    root._tilesMargin

                VideoChip { text: root._mainKind }

                VideoChip {
                    text:       qsTr("REC %1").arg(root._recordingText)
                    recording:  true
                    visible:    root.videoManager.recording
                }
            }

            Rectangle {
                anchors.left:   parent.left
                anchors.right:  parent.right
                anchors.bottom: parent.bottom
                height:         pipName.implicitHeight + root._tilesMargin * 3
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: Qt.rgba(0.03, 0.03, 0.05, 0.85) }
                }

                Row {
                    anchors.left:           parent.left
                    anchors.right:          parent.right
                    anchors.bottom:         parent.bottom
                    // Clear of the picture-in-picture's hide button in the bottom left corner
                    anchors.leftMargin:     ScreenTools.defaultFontPixelHeight * 2.8
                    anchors.rightMargin:    root._tilesMargin
                    anchors.bottomMargin:   root._tilesMargin
                    spacing:                root._tilesMargin

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width:                  ScreenTools.defaultFontPixelHeight * 0.4
                        height:                 width
                        radius:                 width / 2
                        color:                  root._mainSource.noSignal ? QGroundControl.globalPalette.textSecondary
                                                                          : (root._streamLost ? QGroundControl.globalPalette.colorOrange
                                                                                              : QGroundControl.globalPalette.colorGreen)
                    }

                    QGCLabel {
                        id:             pipName
                        width:          parent.width - x - pipStats.width - parent.spacing
                        text:           root._mainSource.displayName
                        textFormat:     Text.PlainText
                        color:          "white"
                        font.pointSize: ScreenTools.smallFontPointSize
                        font.weight:    Font.DemiBold
                        elide:          Text.ElideRight
                    }

                    QGCLabel {
                        id:             pipStats
                        text: {
                            const size = root._mainSource.videoSize
                            const stats = root._mainSource.stats
                            if (size.height <= 0) {
                                return ""
                            }
                            return size.height + "p" + (stats.valid && stats.fps > 0 ? Math.round(stats.fps) : "")
                        }
                        color:          Qt.alpha("white", 0.7)
                        font.family:    ScreenTools.numericFontFamily
                        font.pointSize: ScreenTools.smallFontPointSize * 0.9
                    }
                }
            }
        }
    }

    VideoSourcesPanel {
        id:             sourcesPanel
        objectName:     "videoViewSourcesPanel"
        videoManager:   root.videoManager
    }

    QGCLabel {
        id: fullScreenHint

        text: qsTr("Double-click to exit full screen")
        font.pointSize: ScreenTools.largeFontPointSize
        visible: root.interactive && root.videoManager.fullScreen
        anchors.centerIn: parent

        // Starts over each time the hint is shown. Left to itself it runs once, from when the view was created.
        PropertyAnimation on opacity {
            running: fullScreenHint.visible
            duration: 10000
            from: 1.0
            to: 0.0
            easing.type: Easing.InExpo
        }
    }

    // Over the tiles. It leaves a press to a tile by where the tiles are placed, not by whether one takes it: a press
    // on a tile that doesn't take it, as can happen right after a tap selects a tile, is nobody's.
    MouseArea {
        id: mouseArea

        property real _pressX: 0
        property real _pressY: 0
        property bool _dragging: false
        property bool _doubleClicked: false
        // A second finger made the press a pinch, which is neither a click nor a drag.
        property bool _pinched: false
        readonly property real _dragThreshold: 10

        function pinchBegan() {
            mouseArea._pinched = true
            if (mouseArea._dragging) {
                // The drag spans nothing: it ends where it began.
                root.dragEnded(mouseArea._pressX, mouseArea._pressY)
                mouseArea._dragging = false
            }
        }

        objectName:     "videoViewMouseArea"
        anchors.fill:   parent
        enabled:        root.interactive

        // Defer single-click handling so a double-click (fullscreen toggle) doesn't also
        // report an unintended click on its first click.
        Timer {
            id:         singleClickTimer
            objectName: "videoViewClickTimer"

            property real clickX: 0
            property real clickY: 0

            interval:   Qt.styleHints.mouseDoubleClickInterval
            repeat:     false

            onTriggered: root.clicked(singleClickTimer.clickX, singleClickTimer.clickY)
        }

        onDoubleClicked: (mouse) => {
            if (root._ownedAt(mouse.x, mouse.y)) {
                mouse.accepted = false
                return
            }
            // Fires on the second press of a double-click. The second release still emits
            // onReleased, so flag it to prevent re-arming the single-click timer.
            mouseArea._doubleClicked = true
            singleClickTimer.stop()
            root.videoManager.fullScreen = !root.videoManager.fullScreen
        }

        onPressed: (mouse) => {
            // A press on a video tile is the tile's, which is below this area.
            if (root._ownedAt(mouse.x, mouse.y)) {
                mouse.accepted = false
                return
            }
            mouseArea._pressX = mouse.x
            mouseArea._pressY = mouse.y
            mouseArea._dragging = false
            mouseArea._pinched = false
            // Clear any stale flag (e.g. double-click followed by drag releases through the
            // drag branch without consuming it). Safe: pressed is emitted before doubleClicked.
            mouseArea._doubleClicked = false
        }

        onPositionChanged: (mouse) => {
            if (mouseArea._pinched) {
                return
            }
            if (!mouseArea._dragging
                    && (Math.abs(mouse.x - mouseArea._pressX) >= mouseArea._dragThreshold
                        || Math.abs(mouse.y - mouseArea._pressY) >= mouseArea._dragThreshold)) {
                mouseArea._dragging = true
                root.dragStarted(mouseArea._pressX, mouseArea._pressY)
            }
            if (mouseArea._dragging) {
                root.dragMoved(mouse.x, mouse.y)
            }
        }

        onReleased: (mouse) => {
            if (mouseArea._pinched) {
                return
            }
            if (mouseArea._dragging) {
                root.dragEnded(mouse.x, mouse.y)
            } else if (mouseArea._doubleClicked) {
                // Second release of a double-click - fullscreen toggle already handled
                mouseArea._doubleClicked = false
            } else {
                singleClickTimer.clickX = mouse.x
                singleClickTimer.clickY = mouse.y
                singleClickTimer.restart()
            }
            mouseArea._dragging = false
        }
    }
}
