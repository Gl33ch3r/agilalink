import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// One required component in the setup checklist on the Summary page: its icon, name, description and whether it is
/// done. Opens the component's setup page when clicked.
Rectangle {
    id: control

    property string text
    property string description
    property string iconSource
    property int    step:       0       ///< Place in the setup order, from 1; 0 hides it
    property bool   done:       false
    property bool   next:       false
    property bool   clickable:  true
    property bool   compact:    false   ///< One row: icon, name and status, for narrow pages

    signal clicked()

    readonly property bool _needsAction: !done

    Layout.fillWidth:   true
    implicitHeight:     cardLayout.implicitHeight + ScreenTools.defaultFontPixelHeight * (compact ? 1.2 : 2)
    radius:             ScreenTools.defaultFontPixelHeight * 1.125
    color:              qgcPal.windowPanel
    border.color:       _needsAction ? Qt.alpha(qgcPal.warningText, 0.35)
                                     : (clickable && mouseArea.containsMouse ? qgcPal.glassBorder : qgcPal.borderSubtle)

    QGCPalette { id: qgcPal }

    // A component that still needs setup carries a faint amber wash from the top
    Rectangle {
        anchors.fill:   parent
        radius:         parent.radius
        visible:        control._needsAction
        gradient: Gradient {
            GradientStop { position: 0;   color: Qt.alpha(qgcPal.warningText, 0.06) }
            GradientStop { position: 0.6; color: "transparent" }
        }
    }

    MouseArea {
        id:             mouseArea
        anchors.fill:   parent
        hoverEnabled:   true
        cursorShape:    control.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (control.clickable) {
                control.clicked()
            }
        }
    }

    ColumnLayout {
        id:                 cardLayout
        anchors.left:       parent.left
        anchors.right:      parent.right
        anchors.top:        parent.top
        anchors.margins:    ScreenTools.defaultFontPixelHeight * (control.compact ? 0.6 : 1)
        spacing:            ScreenTools.defaultFontPixelHeight * 0.5

        RowLayout {
            Layout.fillWidth:   true

            Rectangle {
                Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 2.6
                Layout.preferredHeight: Layout.preferredWidth
                radius:                 ScreenTools.defaultFontPixelHeight * 0.75
                color:                  qgcPal.windowCard
                border.color:           qgcPal.borderSubtle

                QGCColoredImage {
                    anchors.centerIn:   parent
                    width:              parent.width * 0.5
                    height:             width
                    sourceSize.height:  height
                    source:             control.iconSource
                    color:              qgcPal.textPrimary
                    fillMode:           Image.PreserveAspectFit
                    visible:            control.iconSource !== ""
                }
            }

            VehicleSummaryLabel {
                Layout.fillWidth:   true
                Layout.leftMargin:  ScreenTools.defaultFontPixelWidth
                text:               control.text
                font.weight:        Font.DemiBold
                elide:              Text.ElideRight
                visible:            control.compact
            }

            VehicleSummaryLabel {
                Layout.fillWidth:   true
                Layout.leftMargin:  ScreenTools.defaultFontPixelWidth
                text:               qsTr("STEP %1").arg(control.step)
                color:              qgcPal.textSecondary
                font.pointSize:     ScreenTools.smallFontPointSize * 0.9
                font.weight:        Font.DemiBold
                font.letterSpacing: 1
                visible:            !control.compact && control.step > 0
            }

            Item {
                Layout.fillWidth:   true
                visible:            !control.compact && control.step <= 0
            }

            // Status tag
            Rectangle {
                Layout.alignment:       Qt.AlignTop
                Layout.preferredWidth:  tagRow.implicitWidth + ScreenTools.defaultFontPixelHeight
                Layout.preferredHeight: tagRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.4
                radius:                 height / 2
                color:                  Qt.alpha(control.done ? qgcPal.successText : qgcPal.warningText, 0.12)

                Row {
                    id:                 tagRow
                    anchors.centerIn:   parent
                    spacing:            ScreenTools.defaultFontPixelWidth * 0.5

                    QGCColoredImage {
                        anchors.verticalCenter: parent.verticalCenter
                        width:                  ScreenTools.defaultFontPixelHeight * 0.7
                        height:                 width
                        sourceSize.height:      height
                        source:                 "/qmlimages/Check.svg"
                        color:                  qgcPal.successText
                        visible:                control.done
                    }

                    VehicleSummaryLabel {
                        text:           control.done ? qsTr("Done") : control.next ? qsTr("Next") : qsTr("To do")
                        font.pointSize: ScreenTools.smallFontPointSize
                        font.weight:    Font.DemiBold
                        color:          control.done ? qgcPal.successText : qgcPal.warningText
                    }
                }
            }
        }

        VehicleSummaryLabel {
            Layout.fillWidth:   true
            Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.25
            text:               control.text
            font.weight:        Font.DemiBold
            font.pointSize:     ScreenTools.defaultFontPointSize * 1.05
            elide:              Text.ElideRight
            visible:            !control.compact
        }

        VehicleSummaryLabel {
            Layout.fillWidth:   true
            text:               control.description
            color:              qgcPal.textSecondary
            font.pointSize:     ScreenTools.smallFontPointSize
            wrapMode:           Text.WordWrap
            maximumLineCount:   2
            elide:              Text.ElideRight
            visible:            text !== "" && !control.compact
        }

        Row {
            Layout.topMargin:   ScreenTools.defaultFontPixelHeight * 0.5
            spacing:            ScreenTools.defaultFontPixelWidth * 0.4
            visible:            control.clickable && !control.compact

            VehicleSummaryLabel {
                text:           control.done ? qsTr("Change") : qsTr("Set up now")
                color:          control.done ? qgcPal.textSecondary : qgcPal.warningText
                font.pointSize: ScreenTools.smallFontPointSize
                font.weight:    control.done ? Font.Normal : Font.DemiBold
            }

            QGCColoredImage {
                anchors.verticalCenter: parent.verticalCenter
                width:                  ScreenTools.defaultFontPixelHeight * 0.8
                height:                 width
                sourceSize.height:      height
                source:                 "/qmlimages/ChevronRight.svg"
                color:                  control.done ? qgcPal.textSecondary : qgcPal.warningText
            }
        }
    }
}
