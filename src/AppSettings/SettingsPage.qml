import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

import QGroundControl
import QGroundControl.FactControls
import QGroundControl.Controls

/// Lays the page's sections out as tiles in two columns, each tile going into the shorter column. A section wider
/// than a column, or a page with a single section, spans the full width. Narrow pages use a single column.
Item {
    id: root

    default property alias contentItem: mainLayout.data
    property int sectionFilter: -1

    readonly property real _spacing:        ScreenTools.defaultFontPixelHeight * 0.9
    readonly property real _minColumnWidth: ScreenTools.defaultFontPixelHeight * 25
    readonly property int  _columns:        mainLayout.width >= _minColumnWidth * 2 + _spacing ? 2 : 1
    readonly property real _columnWidth:    (mainLayout.width - _spacing * (_columns - 1)) / _columns
    // Changes whenever a section shows, hides or changes size, or the page changes width: the layout then runs again.
    // A binding, rather than connections to each section's signals, so that nothing calls into a page that is going.
    readonly property string _layoutKey: {
        let key = mainLayout.width + "/" + root._columns
        for (const child of mainLayout.children) {
            key += ";" + child.visible + ":" + child.implicitWidth + ":" + child.implicitHeight
        }
        return key
    }

    function _layoutSections() {
        let sections = []
        for (const child of mainLayout.children) {
            if (child.visible) {
                sections.push(child)
            }
        }

        let columnBottoms = [0, 0]
        for (const section of sections) {
            const fullWidth = _columns === 1 || sections.length === 1 || section.implicitWidth > _columnWidth
            if (fullWidth) {
                const top = Math.max(columnBottoms[0], columnBottoms[1])
                section.x = 0
                section.y = top
                section.width = mainLayout.width
                section.height = section.implicitHeight
                columnBottoms = [top + section.height + _spacing, top + section.height + _spacing]
            } else {
                const column = columnBottoms[1] < columnBottoms[0] ? 1 : 0
                section.x = column * (_columnWidth + _spacing)
                section.y = columnBottoms[column]
                section.width = _columnWidth
                section.height = section.implicitHeight
                columnBottoms[column] += section.height + _spacing
            }
        }
        mainLayout.height = Math.max(0, Math.max(columnBottoms[0], columnBottoms[1]) - _spacing)
    }

    on_LayoutKeyChanged: layoutTimer.restart()

    // Lays the sections out once per batch of changes, after they have all applied.
    Timer {
        id:             layoutTimer
        interval:       0
        onTriggered:    root._layoutSections()
    }

    QGCFlickable {
        objectName:     "settingsPageFlickable"
        anchors.fill:   parent
        contentWidth:   mainLayout.width
        contentHeight:  mainLayout.height

        Item {
            id:         mainLayout
            objectName: "settingsPageLayout"
            width:      root.width
        }
    }

    Component.onCompleted: layoutTimer.restart()
}
