import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Rounded tile of the Bento layout: a title row with an optional right-aligned detail, then the tile's content
Rectangle {
    id: control

    property string title
    property string detail
    property real   padding: ScreenTools.defaultFontPixelHeight

    default property alias content: contentArea.data
    readonly property alias contentItem: contentArea

    radius:         ScreenTools.defaultFontPixelHeight * 1.125
    color:          qgcPal.windowPanel
    border.color:   qgcPal.borderSubtle

    QGCPalette { id: qgcPal }

    // Faint sheen across the top of the tile
    Rectangle {
        anchors.fill:   parent
        radius:         parent.radius
        gradient: Gradient {
            GradientStop { position: 0;   color: Qt.alpha(qgcPal.textPrimary, 0.025) }
            GradientStop { position: 0.4; color: "transparent" }
        }
    }

    RowLayout {
        id:                 header
        anchors.left:       parent.left
        anchors.right:      parent.right
        anchors.top:        parent.top
        anchors.margins:    control.padding
        spacing:            ScreenTools.defaultFontPixelWidth
        visible:            control.title !== "" || control.detail !== ""

        QGCLabel {
            text:           control.title
            color:          qgcPal.textSecondary
            font.pointSize: ScreenTools.smallFontPointSize
            font.weight:    Font.Medium
        }

        QGCLabel {
            Layout.fillWidth:       true
            horizontalAlignment:    Text.AlignRight
            text:                   control.detail
            color:                  qgcPal.textTertiary
            font.pointSize:         ScreenTools.smallFontPointSize
            elide:                  Text.ElideLeft
        }
    }

    Item {
        id:                     contentArea
        anchors.left:           parent.left
        anchors.right:          parent.right
        anchors.top:            header.visible ? header.bottom : parent.top
        anchors.bottom:         parent.bottom
        anchors.leftMargin:     control.padding
        anchors.rightMargin:    control.padding
        anchors.topMargin:      header.visible ? ScreenTools.defaultFontPixelHeight * 0.6 : control.padding
        anchors.bottomMargin:   control.padding
    }
}
