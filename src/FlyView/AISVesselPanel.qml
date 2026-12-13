import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Details of a ship heard over AIS, opened by clicking its marker on the Fly view map. The values update while the
/// panel is open; it closes when the ship is no longer heard.
DropPanel {
    id: root

    property QtObject vessel   ///< AISVessel

    readonly property bool _alert: !!vessel && vessel.alert
    // A ship that is not moving has no course over ground worth showing
    readonly property bool _moving: !!vessel && !isNaN(vessel.speed) && vessel.speed > 0.3

    // Callers create the panel per click; close() alone would leak it
    onClosed: destroy()
    onVesselChanged: {
        if (!vessel) {
            close()
        }
    }

    function _distance(meters) {
        if (isNaN(meters)) {
            return "--"
        }
        const units = QGroundControl.unitsConversion.appSettingsHorizontalDistanceUnitsString
        const distance = QGroundControl.unitsConversion.metersToAppSettingsHorizontalDistanceUnits(meters)
        if (units === "m" && distance >= 1000) {
            return qsTr("%1 km").arg((distance / 1000).toFixed(2))
        }
        if (units === "ft" && distance >= 5280) {
            return qsTr("%1 mi").arg((distance / 5280).toFixed(2))
        }
        return distance.toFixed(0) + " " + units
    }

    function _minutes(seconds) {
        if (isNaN(seconds)) {
            return "--"
        }
        const total = Math.max(0, Math.round(seconds))
        return Math.floor(total / 60) + ":" + String(total % 60).padStart(2, "0")
    }

    function _degrees(value) {
        return isNaN(value) ? "--" : Math.round(value).toString().padStart(3, "0") + "°"
    }

    sourceComponent: Component {
        ColumnLayout {
            objectName: "aisVesselPanel"
            spacing:    ScreenTools.defaultFontPixelHeight * 0.4
            width:      ScreenTools.defaultFontPixelWidth * 34

            // Name, kind and what it is doing
            ColumnLayout {
                Layout.fillWidth:   true
                spacing:            0

                QGCLabel {
                    Layout.fillWidth:   true
                    text:               root.vessel ? root.vessel.label : ""
                    font.weight:        Font.DemiBold
                    font.pointSize:     ScreenTools.defaultFontPointSize * 1.15
                    color:              root._alert ? qgcPal.colorRed : qgcPal.textPrimary
                    elide:              Text.ElideRight
                }

                QGCLabel {
                    Layout.fillWidth:   true
                    text:               root.vessel ? [root.vessel.typeText, root.vessel.statusText].filter(t => t !== "").join(" · ") : ""
                    color:              qgcPal.textSecondary
                    font.pointSize:     ScreenTools.smallFontPointSize
                }
            }

            // Closest approach, first when it is an alert
            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: approachColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.8
                radius:                 ScreenTools.defaultFontPixelHeight * 0.5
                visible:                !!root.vessel && !isNaN(root.vessel.cpaDistance)
                color:                  Qt.alpha(root._alert ? qgcPal.colorRed : qgcPal.colorGreen, 0.12)
                border.color:           Qt.alpha(root._alert ? qgcPal.colorRed : qgcPal.colorGreen, 0.4)

                ColumnLayout {
                    id:                 approachColumn
                    anchors.left:       parent.left
                    anchors.right:      parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins:    ScreenTools.defaultFontPixelHeight * 0.5
                    spacing:            0

                    QGCLabel {
                        text:           root._alert ? qsTr("Close approach") : qsTr("Closest approach")
                        font.weight:    Font.DemiBold
                        font.pointSize: ScreenTools.smallFontPointSize
                        color:          root._alert ? qgcPal.colorRed : qgcPal.colorGreen
                    }

                    QGCLabel {
                        Layout.fillWidth:   true
                        wrapMode:           Text.WordWrap
                        font.pointSize:     ScreenTools.smallFontPointSize
                        text: {
                            if (!root.vessel) {
                                return ""
                            }
                            return root.vessel.cpaTime < 1
                                   ? qsTr("%1 away and not getting closer").arg(root._distance(root.vessel.range))
                                   : qsTr("Passes %1 from your vehicle in %2").arg(root._distance(root.vessel.cpaDistance))
                                                                             .arg(root._minutes(root.vessel.cpaTime))
                        }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth:   true
                columns:            2
                columnSpacing:      ScreenTools.defaultFontPixelWidth * 2
                rowSpacing:         ScreenTools.defaultFontPixelHeight * 0.2

                KeyLabel { text: qsTr("Range") }
                ValueLabel { text: root.vessel ? root._distance(root.vessel.range) : "--" }
                KeyLabel { text: qsTr("Speed") }
                ValueLabel { text: root.vessel && !isNaN(root.vessel.speed) ? (root.vessel.speed * 1.943844).toFixed(1) + " " + qsTr("kn") : "--" }
                KeyLabel { text: qsTr("Course") }
                ValueLabel { text: root._moving ? root._degrees(root.vessel.course) : "--" }
                KeyLabel { text: qsTr("Heading") }
                ValueLabel { text: root.vessel ? root._degrees(root.vessel.heading) : "--" }
                KeyLabel { text: qsTr("Size") }
                ValueLabel {
                    text: !root.vessel || isNaN(root.vessel.length) ? "--"
                          : (isNaN(root.vessel.beam) ? qsTr("%1 m long").arg(root.vessel.length)
                                                      : qsTr("%1 × %2 m").arg(root.vessel.length).arg(root.vessel.beam))
                }
                KeyLabel { text: qsTr("MMSI") }
                ValueLabel { text: root.vessel ? root.vessel.mmsi : "--" }
                KeyLabel { text: qsTr("Callsign") }
                ValueLabel { text: root.vessel && root.vessel.callsign !== "" ? root.vessel.callsign : "--" }
                KeyLabel { text: qsTr("Position") }
                ValueLabel {
                    text: root.vessel && root.vessel.coordinate.isValid
                          ? root.vessel.coordinate.latitude.toFixed(5) + ", " + root.vessel.coordinate.longitude.toFixed(5) : "--"
                }
                KeyLabel { text: qsTr("Last heard") }
                ValueLabel { text: root.vessel ? qsTr("%1 s ago").arg(root.vessel.secondsSinceUpdate) : "--" }
            }
        }
    }

    QGCPalette { id: qgcPal }

    component KeyLabel: QGCLabel {
        color:          qgcPal.textSecondary
        font.pointSize: ScreenTools.smallFontPointSize
    }

    component ValueLabel: QGCLabel {
        Layout.fillWidth:       true
        horizontalAlignment:    Text.AlignRight
        font.family:            ScreenTools.numericFontFamily
        font.pointSize:         ScreenTools.smallFontPointSize
    }
}
