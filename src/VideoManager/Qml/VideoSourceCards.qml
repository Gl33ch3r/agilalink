pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// Where the video comes from, as cards: a network stream, a capture card or USB camera, the vehicle's own camera found
// over MAVLink, or no video. Picks the video source setting's kind; the stream type or the device is picked below.
GridLayout {
    id: root

    /// The setting the cards pick the kind of.
    readonly property var fact: root._settings.videoSource
    /// The vehicle's camera configures the video, as the settings page tells.
    property bool autoStream: QGroundControl.videoManager.autoStreamConfigured

    readonly property VideoSettings _settings: QGroundControl.settingsManager.videoSettings
    readonly property string _source: root._settings.videoSource.rawValue
    readonly property string _kind: root.autoStream ? "vehicle"
                                    : (root._source === root._settings.disabledVideoSource || root._source === "" ? "off"
                                       : (root._settings.isCameraSource(root._source) ? "capture" : "network"))
    readonly property real _cardMinWidth: ScreenTools.defaultFontPixelHeight * 10
    property bool _noCameraHint: false

    function _choose(kind) {
        root._noCameraHint = false
        if (kind === root._kind || root.autoStream) {
            return
        }
        if (kind === "network") {
            root._settings.videoSource.rawValue = root._settings.rtspVideoSource
        } else if (kind === "off") {
            root._settings.videoSource.rawValue = root._settings.disabledVideoSource
        } else if (kind === "capture") {
            const cameras = root._settings.videoSource.enumValues.filter(value => root._settings.isCameraSource(value)
                                                                                  && root._settings.cameraAttached(value))
            if (cameras.length > 0) {
                root._settings.videoSource.rawValue = cameras[0]
            } else {
                root._noCameraHint = true
            }
        }
    }

    // The vehicle's camera configures the video while it does: there is no source to pick.
    enabled:        !root.autoStream
    columns:        Math.max(1, Math.min(_cards.length, Math.floor((width + columnSpacing) / (root._cardMinWidth + columnSpacing))))
    columnSpacing:  ScreenTools.defaultFontPixelWidth
    rowSpacing:     columnSpacing

    readonly property var _cards: {
        let cards = [
            { kind: "network", icon: "/qmlimages/VideoStream.svg", title: qsTr("Network stream"), detail: qsTr("RTSP, UDP, TCP or MPEG-TS") },
            { kind: "capture", icon: "/qmlimages/VideoHdmi.svg", title: qsTr("Capture card or USB camera"), detail: qsTr("HDMI, SDI or analog receiver over USB") },
        ]
        if (root.autoStream) {
            cards.push({ kind: "vehicle", icon: "/qmlimages/VideoPhoto.svg", title: qsTr("Vehicle camera"), detail: qsTr("Found over MAVLink") })
        }
        cards.push({ kind: "off", icon: "/qmlimages/VideoOff.svg", title: qsTr("No video"), detail: qsTr("Turn the video off") })
        return cards
    }

    QGCPalette { id: qgcPal; colorGroupEnabled: root.enabled }

    Repeater {
        model: root._cards

        AbstractButton {
            id: card

            required property var modelData

            objectName:             "videoSourceCard_" + card.modelData.kind
            Layout.fillWidth:       true
            Layout.preferredWidth:  root._cardMinWidth
            implicitHeight:         cardLayout.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.6
            hoverEnabled:           !ScreenTools.isMobile
            padding:                ScreenTools.defaultFontPixelHeight * 0.8
            checked:                root._kind === card.modelData.kind

            background: Rectangle {
                radius:         ScreenTools.defaultFontPixelHeight * 0.85
                color:          card.checked ? qgcPal.windowInset : (card.hovered ? qgcPal.windowCard : qgcPal.windowPanel)
                border.color:   card.checked ? qgcPal.accent : qgcPal.glassBorder

                Rectangle {
                    anchors.fill:   parent
                    radius:         parent.radius
                    color:          qgcPal.accent
                    opacity:        0.1
                    visible:        card.checked
                }
            }

            contentItem: ColumnLayout {
                id:         cardLayout
                spacing:    ScreenTools.defaultFontPixelHeight * 0.3

                Rectangle {
                    Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 2.1
                    Layout.preferredHeight: Layout.preferredWidth
                    Layout.bottomMargin:    ScreenTools.defaultFontPixelHeight * 0.2
                    radius:                 ScreenTools.defaultFontPixelHeight * 0.6
                    color:                  qgcPal.windowInset
                    gradient:               card.checked ? cardGradient : null

                    AccentGradient { id: cardGradient }

                    QGCColoredImage {
                        anchors.centerIn:   parent
                        width:              parent.width * 0.52
                        height:             width
                        sourceSize.height:  height
                        source:             card.modelData.icon
                        color:              card.checked ? qgcPal.accentText : qgcPal.textPrimary
                    }
                }

                QGCLabel {
                    Layout.fillWidth:   true
                    text:               card.modelData.title
                    font.weight:        Font.DemiBold
                    elide:              Text.ElideRight
                }

                QGCLabel {
                    Layout.fillWidth:   true
                    text:               card.modelData.detail
                    color:              qgcPal.textTertiary
                    font.pointSize:     ScreenTools.smallFontPointSize
                    elide:              Text.ElideRight
                }
            }

            onClicked: root._choose(card.modelData.kind)
        }
    }

    QGCLabel {
        Layout.columnSpan:  root.columns
        Layout.fillWidth:   true
        text:               root.autoStream
                                ? qsTr("The vehicle's camera configures the video over MAVLink. The other sources apply once it no longer does.")
                                : qsTr("No capture card or USB camera is plugged in. Plug one in and choose it again.")
        color:              root.autoStream ? qgcPal.textSecondary : qgcPal.colorOrange
        font.pointSize:     ScreenTools.smallFontPointSize
        wrapMode:           Text.WordWrap
        visible:            root.autoStream || root._noCameraHint
    }
}
