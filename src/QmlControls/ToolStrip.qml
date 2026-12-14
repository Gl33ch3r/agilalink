import QtQuick
import QtQuick.Controls

import QGroundControl
import QGroundControl.Controls

Rectangle {
    id:         _root
    color:          "transparent"
    width:          horizontal ? Math.min(maxWidth, buttonGrid.width + flickable.anchors.margins * 2)
                               : (showLabels ? _labelledWidth + flickable.anchors.margins * 2 : ScreenTools.defaultFontPixelHeight * 3.3)
    height:         horizontal ? ScreenTools.defaultFontPixelHeight * 3
                               : Math.min(maxHeight, buttonGrid.height + (flickable.anchors.margins * 2))
    radius:         horizontal || showLabels ? ScreenTools.defaultFontPixelHeight * 0.875 : width / 2

    property alias  model:              repeater.model
    property real   maxHeight           ///< Maximum height for control, determines whether text is hidden to make control shorter
    property real   maxWidth:           Number.MAX_VALUE    ///< Maximum width of a horizontal strip
    property var    fontSize:           ScreenTools.smallFontPointSize
    property bool   showLabels:         false   ///< Icons only by default; each button names itself in a tooltip
    property bool   horizontal:         false   ///< A row of labelled segments, for a bar along the bottom edge

    property var _dropPanel: dropPanel

    /// Whether any action is shown; a strip without one has nothing to draw.
    /// Reads the actions, not the buttons: a button's visible is false while the strip itself is hidden, so a strip
    /// hidden by this property would otherwise never show again.
    readonly property bool hasVisibleButtons: {
        for (let i = 0; i < repeater.count; i++) {
            const button = repeater.itemAt(i)
            if (button && button.toolStripAction && button.toolStripAction.visible) {
                return true
            }
        }
        return false
    }

    // A labelled vertical strip is as wide as its widest visible row
    readonly property real _labelledWidth: {
        let widest = 0
        for (let i = 0; i < repeater.count; i++) {
            const button = repeater.itemAt(i)
            if (button && button.visible) {
                widest = Math.max(widest, button.implicitSegmentWidth)
            }
        }
        return widest
    }

    function simulateClick(buttonIndex) {
        var button = repeater.itemAt(buttonIndex)
        if (button.checkable) {
            button.checked = !button.checked
        }
        button.clicked()
    }

    signal dropped(int index)

    GlassPanel {
        anchors.fill:   parent
        radius:         _root.radius
    }

    DeadMouseArea {
        anchors.fill: parent
    }

    QGCFlickable {
        id:                 flickable
        anchors.margins:    _root.horizontal || showLabels ? ScreenTools.defaultFontPixelHeight * 0.25 : ScreenTools.defaultFontPixelHeight * 0.4
        anchors.fill:       parent
        contentHeight:      _root.horizontal ? height : buttonGrid.height
        contentWidth:       _root.horizontal ? buttonGrid.width : width
        flickableDirection: _root.horizontal ? Flickable.HorizontalFlick : Flickable.VerticalFlick
        clip:               true

        // One row when horizontal, one column otherwise; invisible buttons take no cell
        Grid {
            id:         buttonGrid
            columns:    _root.horizontal ? Math.max(1, repeater.count) : 1
            spacing:    _root.horizontal ? ScreenTools.defaultFontPixelHeight * 0.25 : ScreenTools.defaultFontPixelWidth * 0.25

            Repeater {
                id: repeater

                ToolStripHoverButton {
                    id:                 buttonTemplate
                    width:              _root.horizontal ? implicitSegmentWidth : flickable.width
                    height:             _root.horizontal ? flickable.height : (_root.showLabels ? ScreenTools.defaultFontPixelHeight * 2.4 : width)
                    radius:             _root.horizontal || _root.showLabels ? ScreenTools.defaultFontPixelHeight * 0.625 : width / 2
                    horizontalContent:  _root.horizontal || _root.showLabels
                    alignContentLeft:   !_root.horizontal
                    showLabel:          _root.showLabels || _root.horizontal
                    fontPointSize:      _root.horizontal || _root.showLabels ? ScreenTools.defaultFontPointSize * 0.9 : _root.fontSize
                    toolStripAction:    modelData
                    dropPanel:          _dropPanel
                    onDropped: (index) => _root.dropped(index)

                    onCheckedChanged: {
                        // We deal with exclusive check state manually since usinug autoExclusive caused all sorts of crazt problems
                        if (checked) {
                            for (var i=0; i<repeater.count; i++) {
                                if (i != index) {
                                    var button = repeater.itemAt(i)
                                    if (button.checked) {
                                        button.checked = false
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    ToolStripDropPanel {
        id:         dropPanel
        toolStrip:  _root
        dropUpward: _root.horizontal
    }
}
