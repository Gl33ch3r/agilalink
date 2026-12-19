import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Start card over the Operate view while no vehicle is connected: how to connect one, practise with the simulator or
/// replay a flight log. A vehicle that connects on its own, such as a plugged-in telemetry radio, replaces it.
Item {
    id: control

    property bool dismissed: false

    readonly property real _radius:     ScreenTools.defaultFontPixelHeight * 1.125
    readonly property real _cardWidth:  ScreenTools.defaultFontPixelHeight * 13
    readonly property bool _udp:        QGroundControl.settingsManager.autoConnectSettings.autoConnectUDP.rawValue

    implicitWidth:  layout.implicitWidth + ScreenTools.defaultFontPixelHeight * 3
    implicitHeight: layout.implicitHeight + ScreenTools.defaultFontPixelHeight * 3

    QGCPalette { id: qgcPal }

    GlassPanel {
        anchors.fill:   parent
        radius:         control._radius * 1.4
        strong:         true
    }

    ColumnLayout {
        id:                 layout
        anchors.centerIn:   parent
        spacing:            ScreenTools.defaultFontPixelHeight * 0.6

        Rectangle {
            Layout.alignment:       Qt.AlignHCenter
            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 3.4
            Layout.preferredHeight: Layout.preferredWidth
            radius:                 ScreenTools.defaultFontPixelHeight
            gradient:               AccentGradient { }

            QGCColoredImage {
                anchors.centerIn:   parent
                width:              parent.width * 0.56
                height:             width
                sourceSize.height:  height
                source:             "/res/QGCLogoWhite"
                fillMode:           Image.PreserveAspectFit
                color:              qgcPal.accentText
            }
        }

        QGCLabel {
            Layout.alignment:   Qt.AlignHCenter
            text:               qsTr("No vehicle connected")
            font.pointSize:     ScreenTools.defaultFontPointSize * 1.6
            font.weight:        Font.Bold
        }

        QGCLabel {
            Layout.alignment:   Qt.AlignHCenter
            Layout.bottomMargin: ScreenTools.defaultFontPixelHeight * 0.6
            text:               control._udp ? qsTr("Plug in a telemetry radio, or choose how to start. Listening on UDP.")
                                             : qsTr("Plug in a telemetry radio, or choose how to start.")
            color:              qgcPal.textSecondary
        }

        RowLayout {
            spacing: ScreenTools.defaultFontPixelHeight * 0.75

            StartCard {
                objectName: "operateWelcome_connect"
                caption:    qsTr("CONNECT")
                title:      qsTr("Connect a vehicle")
                detail:     qsTr("Serial, UDP, TCP or Bluetooth")
                action:     qsTr("Comm links")
                primary:    true
                onTriggered: mainWindow.showSettingsTool("Comm Links")
            }

            StartCard {
                objectName: "operateWelcome_train"
                caption:    qsTr("PRACTISE")
                title:      qsTr("Start the simulator")
                detail:     qsTr("Albatross UAS or MQ-9 Reaper")
                action:     qsTr("Open Train")
                visible:    QGroundControl.simulatorAvailable
                onTriggered: mainWindow.showTrainTool()
            }

            StartCard {
                objectName: "operateWelcome_replay"
                caption:    qsTr("REVIEW")
                title:      qsTr("Replay a flight log")
                detail:     qsTr("With the flight's video, in sync")
                action:     qsTr("Analyze")
                onTriggered: mainWindow.showAnalyzeTool()
            }
        }

        QGCLabel {
            objectName:         "operateWelcome_dismiss"
            Layout.alignment:   Qt.AlignHCenter
            Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.4
            text:               qsTr("Show the map")
            color:              dismissMouse.containsMouse ? qgcPal.textPrimary : qgcPal.textSecondary
            font.underline:     dismissMouse.containsMouse

            QGCMouseArea {
                id:             dismissMouse
                anchors.fill:   parent
                hoverEnabled:   true
                onClicked:      control.dismissed = true
            }
        }
    }

    /// One way to start: what it is, a line about it and a button
    component StartCard: Rectangle {
        id: card

        property string caption
        property string title
        property string detail
        property string action
        property bool   primary: false

        signal triggered()

        Layout.preferredWidth:  control._cardWidth
        implicitHeight:         cardColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 2
        radius:                 control._radius
        color:                  qgcPal.windowPanel
        border.color:           primary ? Qt.alpha(qgcPal.accent, 0.6) : qgcPal.borderSubtle

        ColumnLayout {
            id:                 cardColumn
            anchors.left:       parent.left
            anchors.right:      parent.right
            anchors.top:        parent.top
            anchors.margins:    ScreenTools.defaultFontPixelHeight
            spacing:            ScreenTools.defaultFontPixelHeight * 0.3

            QGCLabel {
                text:               card.caption
                color:              card.primary ? qgcPal.accentAlt : qgcPal.textTertiary
                font.pointSize:     ScreenTools.smallFontPointSize * 0.9
                font.weight:        Font.Bold
                font.letterSpacing: 1.2
            }

            QGCLabel {
                Layout.fillWidth:   true
                text:               card.title
                font.weight:        Font.DemiBold
                font.pointSize:     ScreenTools.defaultFontPointSize * 1.1
                elide:              Text.ElideRight
            }

            QGCLabel {
                Layout.fillWidth:   true
                text:               card.detail
                color:              qgcPal.textSecondary
                font.pointSize:     ScreenTools.smallFontPointSize
                elide:              Text.ElideRight
            }

            QGCButton {
                objectName:         card.objectName + "_button"
                Layout.fillWidth:   true
                Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.5
                primary:            card.primary
                text:               card.action
                onClicked:          card.triggered()
            }
        }
    }
}
