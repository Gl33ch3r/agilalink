import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

Button {
    id:             control
    padding:        ScreenTools.defaultFontPixelWidth * 0.75
    leftPadding:    ScreenTools.defaultFontPixelWidth * 1.25
    topPadding:     ScreenTools.defaultFontPixelHeight * 0.45
    bottomPadding:  topPadding
    hoverEnabled:   !ScreenTools.isMobile
    autoExclusive:  true
    icon.color:     textColor

    property color textColor: checked || (enabled && hovered) ? qgcPal.textPrimary : qgcPal.textSecondary
    property bool expandable: false
    property bool expanded:   false
    property color statusColor: "transparent"   ///< Dot after the label, hidden when transparent

    signal toggleExpand()

    QGCPalette {
        id:                 qgcPal
        colorGroupEnabled:  control.enabled
    }

    background: Rectangle {
        color:          checked || pressed ? qgcPal.windowInset : (enabled && hovered ? qgcPal.windowCard : "transparent")
        border.width:   checked || pressed ? 1 : 0
        border.color:   qgcPal.glassBorder
        radius:         ScreenTools.defaultFontPixelHeight * 0.625

        // Selection marker on the leading edge, as on the navigation rail
        Rectangle {
            anchors.left:           parent.left
            anchors.leftMargin:     1
            anchors.verticalCenter: parent.verticalCenter
            width:                  ScreenTools.defaultFontPixelHeight * 0.19
            height:                 parent.height * 0.5
            radius:                 width / 2
            visible:                control.checked
            gradient:               AccentGradient { orientation: Gradient.Vertical }
        }
    }

    contentItem: RowLayout {
        spacing: ScreenTools.defaultFontPixelWidth

        QGCColoredImage {
            source:             control.icon.source
            color:              control.icon.color
            width:              ScreenTools.defaultFontPixelHeight * 1.05
            height:             width
            sourceSize.height:  height
        }

        QGCLabel {
            id:                     displayText
            Layout.fillWidth:       true
            text:                   control.text
            color:                  control.textColor
            font.weight:            Font.Medium
            horizontalAlignment:    QGCLabel.AlignLeft
            elide:                  Text.ElideRight
        }

        Rectangle {
            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 0.45
            Layout.preferredHeight: Layout.preferredWidth
            radius:                 width / 2
            color:                  control.statusColor
            visible:                control.statusColor.a > 0
        }

        QGCColoredImage {
            visible:            control.expandable
            source:             "/qmlimages/ChevronRight.svg"
            color:              qgcPal.textTertiary
            width:              ScreenTools.defaultFontPixelHeight * 0.75
            height:             width
            sourceSize.height:  height
            rotation:           control.expanded ? 90 : 0

            MouseArea {
                anchors.fill: parent
                anchors.margins: -ScreenTools.defaultFontPixelWidth
                onClicked: control.toggleExpand()
            }
        }
    }
}
