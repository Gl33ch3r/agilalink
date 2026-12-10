import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Status rail readout: a small caption above a large value row.
ColumnLayout {
    id: control

    property string label

    default property alias content: valueRow.data

    spacing: 0

    QGCPalette { id: qgcPal }

    QGCLabel {
        text:           control.label
        font.pointSize: ScreenTools.smallFontPointSize
        color:          qgcPal.textSecondary
    }

    RowLayout {
        id:      valueRow
        spacing: ScreenTools.defaultFontPixelWidth / 2
    }
}
