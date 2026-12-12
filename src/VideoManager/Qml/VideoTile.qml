pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls

import QGroundControl
import QGroundControl.Controls

// One video source in a tile: its picture, a tag for the kind of source, its state and its name, or why there is no
// picture. A tap makes the source the main picture.
Rectangle {
    id: root

    /// The source shown: a stream or the USB camera.
    required property VideoStreamController source
    /// The manager the source is one of.
    property VideoManager videoManager: QGroundControl.videoManager
    /// Whether the tile is on display, as its row is: the source plays into it only then.
    property bool shown: true
    /// Shows the source's resolution and frame rate on the name bar.
    property bool showStats: QGroundControl.settingsManager.videoSettings.videoTileStats.rawValue

    // A lost stream's last frame stays up, under a notice, while it reconnects.
    readonly property bool _streamLost: root.source.reconnecting
    readonly property bool _noSignal: root.source.noSignal
    readonly property bool _hasPicture: root.source.decoding || root._streamLost
    readonly property bool _isCamera: root.source.role === VideoSourceRole.Camera
    readonly property bool _isThermal: root.source.role === VideoSourceRole.Thermal
    readonly property real _margin: ScreenTools.defaultFontPixelHeight * 0.4
    readonly property real _radius: ScreenTools.defaultFontPixelHeight * 0.8
    readonly property string _kind: root._isThermal ? qsTr("Thermal")
                                                    : (root._isCamera ? qsTr("USB") : root._shortTransport(root.source.transport))
    readonly property string _statsText: {
        if (!root.showStats || !root.source.decoding) {
            return ""
        }
        const size = root.source.videoSize
        const fps = root.source.stats.valid ? Math.round(root.source.stats.fps) : 0
        const lines = size.height > 0 ? size.height + "p" : ""
        return fps > 0 ? lines + fps : lines
    }

    // "RTP/UDP (H.264)" and the like read as their protocol on a tag.
    function _shortTransport(transport) {
        const protocol = transport.split(/[ /(]/)[0]
        return protocol !== "" ? protocol : qsTr("Stream")
    }

    color:          "black"
    radius:         root._radius
    border.color:   hoverHandler.hovered ? Qt.alpha("white", 0.35) : Qt.alpha("white", 0.16)
    border.width:   1
    // The placeholder's picture is cropped to fill the tile, and a notice can be taller than a small one.
    clip:           true

    QGCPalette { id: qgcPal }

    HoverHandler {
        id:         hoverHandler
        enabled:    !ScreenTools.isMobile
    }

    NoVideoPlaceholder {
        anchors.fill:       parent
        anchors.margins:    root.border.width
        videoManager:       root.videoManager
        visible:            !root._hasPicture && !root._noSignal
    }

    // The source plays into its output: it has one only while the tile is on display, so the stream of a tile that
    // isn't shown isn't decoded. Not by the tile's visibility: out of sight behind another view, as the Fly View is
    // behind the Plan view, the stream plays on like the main picture's, or coming back would wait for a keyframe.
    Loader {
        anchors.fill:       parent
        anchors.margins:    root.border.width
        active:             root.shown
        visible:            root._hasPicture

        sourceComponent: VideoStreamOutput {
            stream: root.source
        }
    }

    // A capture card without an input signal: diagonal stripes rather than a frozen frame passing for live.
    Rectangle {
        anchors.fill:       parent
        anchors.margins:    root.border.width
        color:              qgcPal.windowPanel
        visible:            root._noSignal && !root._hasPicture

        Canvas {
            anchors.fill:   parent
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                ctx.strokeStyle = Qt.alpha(qgcPal.textPrimary, 0.05)
                ctx.lineWidth = ScreenTools.defaultFontPixelHeight * 0.35
                const step = ScreenTools.defaultFontPixelHeight * 0.8
                for (let x = -height; x < width; x += step) {
                    ctx.beginPath()
                    ctx.moveTo(x, height)
                    ctx.lineTo(x + height, 0)
                    ctx.stroke()
                }
            }
        }
    }

    // Frozen video must not pass for live.
    Column {
        anchors.centerIn:   parent
        anchors.verticalCenterOffset: -nameBar.height / 3
        spacing:            root._margin
        visible:            root._streamLost && !root._noSignal

        BusyIndicator {
            anchors.horizontalCenter: parent.horizontalCenter
            width:              ScreenTools.defaultFontPixelHeight * 1.6
            height:             width
            running:            parent.visible
        }

        VideoStatusLabel {
            anchors.horizontalCenter: parent.horizontalCenter
            maximumWidth:       root.width - (2 * root._margin)
            text:               qsTr("VIDEO LOST - RECONNECTING")
        }
    }

    Loader {
        anchors.centerIn:   parent
        anchors.verticalCenterOffset: -nameBar.height / 3
        active:             root._noSignal

        sourceComponent: Column {
            spacing:            root._margin / 2

            QGCColoredImage {
                anchors.horizontalCenter: parent.horizontalCenter
                width:              ScreenTools.defaultFontPixelHeight * 1.4
                height:             width
                sourceSize.height:  height
                source:             "/qmlimages/VideoNoSignal.svg"
                color:              "white"
                opacity:            0.7
            }

            VideoStatusLabel {
                anchors.horizontalCenter: parent.horizontalCenter
                maximumWidth:       root.width - (2 * root._margin)
                text:               qsTr("NO SIGNAL")
            }
        }
    }

    // The kind of source, top left
    Rectangle {
        x:              root._margin
        y:              root._margin
        width:          kindLabel.implicitWidth + root._margin * 2
        height:         kindLabel.implicitHeight + root._margin
        radius:         height / 2
        color:          Qt.rgba(0.04, 0.05, 0.07, 0.62)
        border.color:   Qt.alpha("white", 0.12)
        visible:        root.width > ScreenTools.defaultFontPixelHeight * 6

        QGCLabel {
            id:                 kindLabel
            anchors.centerIn:   parent
            text:               root._kind
            color:              "white"
            font.pointSize:     ScreenTools.smallFontPointSize * 0.9
            font.weight:        Font.DemiBold
        }
    }

    // The name, its state and its stats, along the bottom over a fade
    Item {
        id:             nameBar
        anchors.left:   parent.left
        anchors.right:  parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.border.width
        height:         nameLabel.implicitHeight + root._margin * 2.5
        visible:        nameLabel.text !== ""

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: Qt.rgba(0.03, 0.03, 0.05, 0.88) }
            }
        }

        Row {
            anchors.left:           parent.left
            anchors.right:          parent.right
            anchors.bottom:         parent.bottom
            anchors.margins:        root._margin
            spacing:                root._margin

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width:                  ScreenTools.defaultFontPixelHeight * 0.4
                height:                 width
                radius:                 width / 2
                color:                  root._noSignal ? qgcPal.textTertiary
                                                       : (root._streamLost ? qgcPal.colorOrange
                                                                           : (root.source.decoding ? qgcPal.colorGreen : qgcPal.textTertiary))
            }

            QGCLabel {
                id:                 nameLabel
                width:              parent.width - x - statsLabel.width - parent.spacing
                text:               root.source.displayName
                textFormat:         Text.PlainText
                color:              "white"
                font.pointSize:     ScreenTools.smallFontPointSize
                font.weight:        Font.DemiBold
                elide:              Text.ElideRight
            }

            QGCLabel {
                id:                 statsLabel
                text:               root._statsText
                color:              Qt.alpha("white", 0.7)
                font.family:        ScreenTools.numericFontFamily
                font.pointSize:     ScreenTools.smallFontPointSize * 0.9
                visible:            text !== ""
            }
        }
    }

    MouseArea {
        anchors.fill:   parent
        onClicked:      root.videoManager.selectSource(root.source)
        // Taken, so that the second tap of a double tap selects nothing more: the tile that took the selected one's
        // place is under it.
        onDoubleClicked: (mouse) => { mouse.accepted = true }
    }

    // On hover, full screen from the top right corner: a tap elsewhere makes the source the main picture. The icon is a
    // plain image, so the tile needs no image provider.
    AbstractButton {
        id:                 fullScreenButton
        objectName:         "videoTile_fullScreen"
        anchors.right:      parent.right
        anchors.top:        parent.top
        anchors.margins:    root._margin
        width:              ScreenTools.defaultFontPixelHeight * 1.7
        height:             width
        hoverEnabled:       true
        visible:            hoverHandler.hovered && root._hasPicture && !root._streamLost && !root._noSignal
                            && root.width > ScreenTools.defaultFontPixelHeight * 7

        background: Rectangle {
            radius:         ScreenTools.defaultFontPixelHeight * 0.5
            color:          Qt.rgba(0.04, 0.05, 0.07, fullScreenButton.hovered ? 0.85 : 0.62)
            border.color:   Qt.alpha("white", 0.16)
        }

        contentItem: Item {
            Image {
                anchors.centerIn:   parent
                width:              ScreenTools.defaultFontPixelHeight * 0.85
                height:             width
                sourceSize.width:   width
                sourceSize.height:  height
                source:             "qrc:/qmlimages/VideoFullScreen.svg"
            }
        }

        onClicked: {
            root.videoManager.selectSource(root.source)
            root.videoManager.fullScreen = true
        }

        ToolTip.visible:    fullScreenButton.hovered
        ToolTip.delay:      500
        ToolTip.text:       qsTr("Show full screen")
    }
}
