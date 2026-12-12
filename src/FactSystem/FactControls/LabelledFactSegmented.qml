import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// A label with the enum choices of a Fact shown side by side. The label moves above the choices when the row is
/// too narrow for both.
GridLayout {
    id: root

    property string label:          fact ? fact.label : ""
    property Fact   fact
    property var    displayStrings: []  ///< Short labels to show instead of the enum strings, in enum order

    readonly property var _options: displayStrings.length > 0 ? displayStrings : (fact ? fact.enumStrings : [])
    readonly property bool _vertical: width > 0 && labelItem.implicitWidth + columnSpacing + segmented.implicitWidth > width

    columns:        _vertical ? 1 : 2
    columnSpacing:  ScreenTools.defaultFontPixelWidth * 2
    rowSpacing:     ScreenTools.defaultFontPixelHeight * 0.4

    QGCLabel {
        id:                 labelItem
        Layout.fillWidth:   true
        text:               root.label
        font.weight:        Font.Medium
    }

    QGCSegmentedControl {
        id:                 segmented
        objectNamePrefix:   root.fact ? "settingsSegment_" + root.fact.name + "_" : ""
        model:              root._options
        currentIndex:       root.fact ? root.fact.enumIndex : -1
        onActivated:        (index) => { root.fact.enumIndex = index }
    }
}
