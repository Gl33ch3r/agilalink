import QtQuick
import QtQuick.Controls

import QGroundControl
import QGroundControl.Controls

Button {
    id:             control
    objectName:     toolStripAction ? toolStripAction.objectName : ""
    width:          contentLayoutItem.contentWidth + (contentMargins * 2)
    height:         width
    // Fills the action's segment in a horizontal strip
    readonly property real implicitSegmentWidth: segmentRow.implicitWidth + ScreenTools.defaultFontPixelHeight * 2
    hoverEnabled:   !ScreenTools.isMobile
    enabled:        toolStripAction ? toolStripAction.enabled : true
    visible:        toolStripAction ? toolStripAction.visible : true
    imageSource:    (toolStripAction && modelData) ? (toolStripAction.showAlternateIcon ? modelData.alternateIconSource : modelData.iconSource) : ""
    text:           toolStripAction ? toolStripAction.text : ""
    checked:        toolStripAction ? toolStripAction.checked : false
    checkable:      toolStripAction ? (toolStripAction.dropPanelComponent || (modelData && modelData.checkable)) : false

    property var    toolStripAction:    undefined
    property var    dropPanel:          undefined
    property alias  radius:             buttonBkRect.radius
    property alias  fontPointSize:      innerText.font.pointSize
    property alias  imageSource:        innerImage.source
    property alias  contentWidth:       innerText.contentWidth

    property bool forceImageScale11: false
    property bool showLabel:         true   ///< Without the label the action's name shows in a tooltip
    property bool horizontalContent: false  ///< Icon beside the label, for a horizontal strip
    property bool alignContentLeft:  false  ///< With horizontalContent, start the content at the left edge
    // "primary" fills the segment with the accent gradient, "danger" draws it in the error color
    readonly property string _emphasis: toolStripAction && toolStripAction.emphasis ? toolStripAction.emphasis : ""
    property real imageScale:        forceImageScale11 && (text == "") ? 0.8 : (showLabel ? 0.6 : 0.5)
    property real contentMargins:    innerText.height * 0.1

    property color _currentContentColor:  _emphasis === "primary" && enabled ? qgcPal.accentText
                                          : (_emphasis === "danger" && enabled ? qgcPal.errorText
                                          : ((checked || pressed) ? qgcPal.accent : qgcPal.textPrimary))
    property color _currentContentColorSecondary:  (checked || pressed) ? qgcPal.textPrimary : qgcPal.accent

    signal dropped(int index)

    ToolTip.visible:    !showLabel && hovered && text !== ""
    ToolTip.text:       text
    ToolTip.delay:      400

    onCheckedChanged: { if (toolStripAction) toolStripAction.checked = checked }

    onClicked: {
        if (mainWindow.allowViewSwitch()) {
            dropPanel.hide()
            if (!toolStripAction.dropPanelComponent) {
                toolStripAction.triggered(this)
            } else if (checked) {
                var panelEdgeTopPoint = horizontalContent ? mapToItem(_root, width / 2, 0) : mapToItem(_root, width, 0)
                dropPanel.show(panelEdgeTopPoint, toolStripAction.dropPanelComponent, this)
                checked = true
                control.dropped(index)
            }
        } else if (checkable) {
            checked = !checked
        }
    }

    QGCPalette { id: qgcPal; colorGroupEnabled: control.enabled }

    contentItem: Item {
        id:                 contentLayoutItem
        anchors.fill:       parent
        anchors.margins:    contentMargins

        Row {
            id:                 segmentRow
            anchors.verticalCenter: parent.verticalCenter
            x:                  control.alignContentLeft ? ScreenTools.defaultFontPixelHeight * 0.75 - contentMargins
                                                         : (parent.width - width) / 2
            spacing:            ScreenTools.defaultFontPixelWidth * 0.8
            visible:            control.horizontalContent

            QGCColoredImage {
                anchors.verticalCenter: parent.verticalCenter
                width:                  ScreenTools.defaultFontPixelHeight
                height:                 width
                sourceSize.height:      height
                source:                 control.imageSource
                color:                  control._currentContentColor
                fillMode:               Image.PreserveAspectFit
                visible:                source != ""
            }

            QGCLabel {
                anchors.verticalCenter: parent.verticalCenter
                text:                   control.text
                color:                  control._currentContentColor
                font.pointSize:         control.fontPointSize
                font.weight:            control.alignContentLeft && !control.checked ? Font.Medium : Font.DemiBold
            }
        }

        Column {
            anchors.centerIn:   parent
            spacing:            0
            visible:            !control.horizontalContent

            Image {
                id:                         innerImageColorful
                height:                     contentLayoutItem.height * imageScale
                width:                      contentLayoutItem.width  * imageScale
                smooth:                     true
                mipmap:                     true
                fillMode:                   Image.PreserveAspectFit
                antialiasing:               true
                sourceSize.height:          height
                sourceSize.width:           width
                anchors.horizontalCenter:   parent.horizontalCenter
                source:                     control.imageSource
                visible:                    source != "" && !!modelData && modelData.fullColorIcon
            }

            QGCColoredImage {
                id:                         innerImage
                height:                     contentLayoutItem.height * imageScale
                width:                      contentLayoutItem.width  * imageScale
                smooth:                     true
                mipmap:                     true
                color:                      _currentContentColor
                fillMode:                   Image.PreserveAspectFit
                antialiasing:               true
                sourceSize.height:          height
                sourceSize.width:           width
                anchors.horizontalCenter:   parent.horizontalCenter
                visible:                    source != "" && !(modelData && modelData.fullColorIcon)

                QGCColoredImage {
                    id:                         innerImageSecondColor
                    source:                     modelData ? modelData.alternateIconSource : ""
                    height:                     contentLayoutItem.height * imageScale
                    width:                      contentLayoutItem.width  * imageScale
                    smooth:                     true
                    mipmap:                     true
                    color:                      _currentContentColorSecondary
                    fillMode:                   Image.PreserveAspectFit
                    antialiasing:               true
                    sourceSize.height:          height
                    sourceSize.width:           width
                    anchors.horizontalCenter:   parent.horizontalCenter
                    visible:                    source != "" && !!modelData && modelData.biColorIcon
                }
            }

            QGCLabel {
                id:                         innerText
                text:                       control.text
                color:                      (control.checked || control.pressed) ? qgcPal.accent : qgcPal.textSecondary
                visible:                    control.showLabel
                anchors.horizontalCenter:   parent.horizontalCenter
                font.bold:                  !innerImage.visible && !innerImageColorful.visible
                opacity:                    !innerImage.visible ? 0.8 : 1.0
            }
        }
    }

    background: Rectangle {
        id:         buttonBkRect
        gradient:   control._emphasis === "primary" && control.enabled ? primaryGradient : null
        color: {
            if (control.checked || control.pressed) {
                return Qt.alpha(qgcPal.accent, 0.16)
            }
            if (control._emphasis === "danger" && control.enabled) {
                return Qt.alpha(qgcPal.errorText, control.hovered ? 0.24 : 0.16)
            }
            if (control.enabled && control.hovered) {
                return Qt.alpha(qgcPal.textPrimary, 0.08)
            }
            // The segments of a horizontal action bar read as buttons on their own
            return control.horizontalContent && !control.alignContentLeft ? Qt.alpha(qgcPal.textPrimary, 0.05) : "transparent"
        }
        border.width:   control._emphasis === "danger" && control.enabled ? 1 : 0
        border.color:   Qt.alpha(qgcPal.errorText, 0.45)

        AccentGradient { id: primaryGradient }
    }
}
