import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.AnalyzeView
import QGroundControl.Controls

/// Flights: every flight flown with this ground station, newest first, with this month's totals and the track,
/// height and battery of the one picked
AnalyzePage {
    id: flightsPage

    objectName:         "analyzeFlightsPage"
    pageComponent:      pageComponent
    pageDescription:    qsTr("Every flight flown from this ground station, from arming to disarming.")

    readonly property real _margin: ScreenTools.defaultFontPixelHeight * 0.75
    readonly property real _radius: ScreenTools.defaultFontPixelHeight * 1.125

    QGCPalette { id: qgcPal; colorGroupEnabled: true }

    FlightLogBook { id: logBook }

    function _duration(seconds) {
        const total = Math.max(0, Math.round(seconds))
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor((total % 3600) / 60)
        const rest = String(total % 60).padStart(2, "0")
        return hours > 0 ? qsTr("%1 h %2 m").arg(hours).arg(minutes) : minutes + ":" + rest
    }

    function _distance(meters) {
        const units = QGroundControl.unitsConversion.appSettingsHorizontalDistanceUnitsString
        const distance = QGroundControl.unitsConversion.metersToAppSettingsHorizontalDistanceUnits(meters)
        if (units === "m" && distance >= 1000) {
            return (distance / 1000).toFixed(1) + " " + qsTr("km")
        }
        if (units === "ft" && distance >= 5280) {
            return (distance / 5280).toFixed(1) + " " + qsTr("mi")
        }
        return distance.toFixed(0) + " " + units
    }

    function _height(meters) {
        return isNaN(meters) ? "--" : QGroundControl.unitsConversion.metersToAppSettingsVerticalDistanceUnits(meters).toFixed(0) + " "
                                      + QGroundControl.unitsConversion.appSettingsVerticalDistanceUnitsString
    }

    function _kindText(kind) {
        switch (kind) {
        case "boat":        return qsTr("USV")
        case "rover":       return qsTr("UGV")
        case "":            return ""
        default:            return qsTr("UAV")
        }
    }

    Component {
        id: pageComponent

        RowLayout {
            id: content

            width:      availableWidth
            height:     availableHeight
            spacing:    flightsPage._margin

            property int selected: logBook.flights.length > 0 ? 0 : -1
            readonly property var _flight: selected >= 0 && selected < logBook.flights.length ? logBook.flights[selected] : null

            ColumnLayout {
                Layout.fillWidth:   true
                Layout.fillHeight:  true
                spacing:            flightsPage._margin

                RowLayout {
                    Layout.fillWidth:   true
                    spacing:            flightsPage._margin

                    Total { label: qsTr("Flight time this month"); value: flightsPage._duration(logBook.monthSeconds) }
                    Total { label: qsTr("Distance this month");    value: flightsPage._distance(logBook.monthDistance) }
                    Total { label: qsTr("Flights logged");          value: logBook.flights.length }
                }

                Rectangle {
                    Layout.fillWidth:   true
                    Layout.fillHeight:  true
                    radius:             flightsPage._radius
                    color:              qgcPal.windowCard
                    border.color:       qgcPal.borderSubtle
                    clip:               true

                    QGCLabel {
                        anchors.centerIn:   parent
                        width:              parent.width * 0.7
                        visible:            logBook.flights.length === 0
                        text:               qsTr("No flights yet. Each flight is logged here when the vehicle disarms.")
                        color:              qgcPal.textSecondary
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode:           Text.WordWrap
                    }

                    ListView {
                        id:                 flightList
                        objectName:         "analyzeFlights_list"
                        anchors.fill:       parent
                        anchors.margins:    1
                        model:              logBook.flights
                        clip:               true
                        visible:            count > 0
                        header:             FlightRow { header: true; width: flightList.width }

                        delegate: FlightRow {
                            required property var modelData
                            required property int index

                            width:      flightList.width
                            flight:     modelData
                            chosen:     index === content.selected
                            onPicked:   content.selected = index
                        }
                    }
                }
            }

            // The flight picked: its track, figures and what to do with it
            Rectangle {
                Layout.preferredWidth:  Math.min(ScreenTools.defaultFontPixelHeight * 24, parent.width * 0.42)
                Layout.fillHeight:      true
                radius:                 flightsPage._radius
                color:                  qgcPal.windowCard
                border.color:           qgcPal.borderSubtle
                visible:                !!content._flight

                ColumnLayout {
                    anchors.fill:       parent
                    anchors.margins:    flightsPage._margin
                    spacing:            flightsPage._margin * 0.6

                    TrackView {
                        objectName:             "analyzeFlights_track"
                        Layout.fillWidth:       true
                        Layout.preferredHeight: width * 0.55
                        track:                  content._flight ? content._flight.track : []
                    }

                    QGCLabel {
                        Layout.fillWidth:   true
                        text:               content._flight ? content._flight.title : ""
                        font.pointSize:     ScreenTools.defaultFontPointSize * 1.2
                        font.weight:        Font.Bold
                        elide:              Text.ElideRight
                    }

                    QGCLabel {
                        text:           content._flight ? Qt.formatDateTime(content._flight.date, "d MMM yyyy · HH:mm") : ""
                        color:          qgcPal.textSecondary
                        font.pointSize: ScreenTools.smallFontPointSize
                    }

                    Figure { label: qsTr("Flight time");    value: content._flight ? flightsPage._duration(content._flight.seconds) : "" }
                    Figure { label: qsTr("Distance");       value: content._flight ? flightsPage._distance(content._flight.distance) : "" }
                    Figure { label: qsTr("Highest");        value: content._flight ? flightsPage._height(content._flight.maxAltitude) : "" }
                    Figure {
                        label: qsTr("Battery used")
                        value: content._flight && !isNaN(content._flight.usedPercent)
                               ? Math.round(content._flight.usedPercent) + "%" : "--"
                    }

                    Item { Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth:   true
                        spacing:            flightsPage._margin * 0.6

                        QGCButton {
                            objectName:         "analyzeFlights_delete"
                            Layout.fillWidth:   true
                            text:               qsTr("Remove")
                            onClicked: {
                                const index = content.selected
                                logBook.removeFlight(index)
                                content.selected = Math.min(index, logBook.flights.length - 1)
                            }
                        }

                        QGCButton {
                            objectName:         "analyzeFlights_logs"
                            Layout.fillWidth:   true
                            primary:            true
                            text:               qsTr("Replay a log")
                            onClicked:          mainWindow.showSettingsTool("Comm Links")
                        }
                    }
                }
            }
        }
    }

    /// A month's total: its name over the value
    component Total: Rectangle {
        id: total

        property string label
        property string value

        Layout.fillWidth:   true
        implicitHeight:     totalColumn.implicitHeight + flightsPage._margin * 1.6
        radius:             flightsPage._radius
        color:              qgcPal.windowCard
        border.color:       qgcPal.borderSubtle

        ColumnLayout {
            id:                     totalColumn
            anchors.left:           parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin:     flightsPage._margin
            spacing:                0

            QGCLabel {
                text:           total.label
                color:          qgcPal.textSecondary
                font.pointSize: ScreenTools.smallFontPointSize
            }

            QGCLabel {
                text:           total.value
                font.family:    ScreenTools.numericFontFamily
                font.weight:    Font.Bold
                font.pointSize: ScreenTools.defaultFontPointSize * 1.5
            }
        }
    }

    /// One flight in the list, or the column titles
    component FlightRow: Rectangle {
        id: row

        property var  flight: null
        property bool header: false
        property bool chosen: false

        signal picked()

        implicitHeight: ScreenTools.defaultFontPixelHeight * (header ? 2 : 2.6)
        color:          chosen ? Qt.alpha(qgcPal.accent, 0.14) : (rowMouse.containsMouse && !header ? qgcPal.windowInset : "transparent")

        Rectangle {
            anchors.left:   parent.left
            width:          3
            height:         parent.height
            color:          qgcPal.accent
            visible:        row.chosen
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width:          parent.width
            height:         1
            color:          qgcPal.borderSubtle
        }

        RowLayout {
            anchors.fill:           parent
            anchors.leftMargin:     flightsPage._margin
            anchors.rightMargin:    flightsPage._margin
            spacing:                flightsPage._margin

            Cell {
                Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 24
                header:     row.header
                text:       row.header ? qsTr("FLIGHT") : (row.flight ? row.flight.title : "")
                strong:     !row.header

                QGCLabel {
                    anchors.right:          parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text:                   row.flight ? flightsPage._kindText(row.flight.kind) : ""
                    color:                  row.flight && row.flight.kind === "boat" ? qgcPal.colorBlue : qgcPal.textTertiary
                    font.pointSize:         ScreenTools.smallFontPointSize * 0.85
                    font.weight:            Font.Bold
                    visible:                !row.header
                }
            }
            Cell { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; header: row.header; text: row.header ? qsTr("DATE") : (row.flight ? Qt.formatDateTime(row.flight.date, "d MMM HH:mm") : ""); muted: true }
            Cell { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 11; header: row.header; text: row.header ? qsTr("TIME") : (row.flight ? flightsPage._duration(row.flight.seconds) : ""); numeric: true }
            Cell { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 11; header: row.header; text: row.header ? qsTr("DISTANCE") : (row.flight ? flightsPage._distance(row.flight.distance) : ""); numeric: true }
            Cell {
                Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 10
                header:     row.header
                text:       row.header ? qsTr("BATTERY") : (row.flight && !isNaN(row.flight.usedPercent) ? Math.round(row.flight.usedPercent) + "%" : "--")
                numeric:    true
            }
        }

        QGCMouseArea {
            id:             rowMouse
            anchors.fill:   parent
            hoverEnabled:   true
            enabled:        !row.header
            onClicked:      row.picked()
        }
    }

    /// One column of a flight row, or its title
    component Cell: QGCLabel {
        property bool header:   false
        property bool strong:   false
        property bool muted:    false
        property bool numeric:  false

        Layout.fillWidth:   true
        elide:              Text.ElideRight
        color:              header ? qgcPal.textTertiary : (muted ? qgcPal.textSecondary : qgcPal.textPrimary)
        font.pointSize:     header ? ScreenTools.smallFontPointSize * 0.85 : ScreenTools.defaultFontPointSize
        font.weight:        header ? Font.Bold : (strong ? Font.DemiBold : Font.Normal)
        font.letterSpacing: header ? 1 : 0
        font.family:        numeric && !header ? ScreenTools.numericFontFamily : ScreenTools.normalFontFamily
    }

    /// The track of a flight drawn to fit, north up, with its start and end marked
    component TrackView: Rectangle {
        id: trackView

        property var track: []

        radius:         flightsPage._radius * 0.75
        color:          qgcPal.windowInset
        border.color:   qgcPal.borderSubtle

        onTrackChanged: trackCanvas.requestPaint()

        QGCLabel {
            anchors.centerIn:   parent
            text:               qsTr("No track")
            color:              qgcPal.textTertiary
            visible:            trackView.track.length < 2
        }

        Canvas {
            id:                 trackCanvas
            anchors.fill:       parent
            anchors.margins:    ScreenTools.defaultFontPixelHeight

            onWidthChanged:     requestPaint()
            onHeightChanged:    requestPaint()

            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const points = trackView.track
                if (points.length < 2 || width <= 0 || height <= 0) {
                    return
                }
                let minLat = Infinity, maxLat = -Infinity, minLon = Infinity, maxLon = -Infinity
                for (const p of points) {
                    minLat = Math.min(minLat, p[0]); maxLat = Math.max(maxLat, p[0])
                    minLon = Math.min(minLon, p[1]); maxLon = Math.max(maxLon, p[1])
                }
                // Longitude shrinks towards the poles
                const lonScale = Math.cos((minLat + maxLat) / 2 * Math.PI / 180)
                const spanX = Math.max((maxLon - minLon) * lonScale, 1e-9)
                const spanY = Math.max(maxLat - minLat, 1e-9)
                const scale = Math.min(width / spanX, height / spanY)
                const offsetX = (width - spanX * scale) / 2
                const offsetY = (height - spanY * scale) / 2
                const x = p => offsetX + (p[1] - minLon) * lonScale * scale
                const y = p => height - offsetY - (p[0] - minLat) * scale

                ctx.lineWidth = Math.max(2, ScreenTools.defaultFontPixelHeight * 0.14)
                ctx.lineJoin = "round"
                ctx.strokeStyle = qgcPal.accentAlt
                ctx.beginPath()
                ctx.moveTo(x(points[0]), y(points[0]))
                for (let i = 1; i < points.length; i++) {
                    ctx.lineTo(x(points[i]), y(points[i]))
                }
                ctx.stroke()

                const dot = ctx.lineWidth * 2
                ctx.fillStyle = qgcPal.successText
                ctx.beginPath()
                ctx.arc(x(points[0]), y(points[0]), dot, 0, Math.PI * 2)
                ctx.fill()
                ctx.fillStyle = qgcPal.accent
                ctx.beginPath()
                ctx.arc(x(points[points.length - 1]), y(points[points.length - 1]), dot, 0, Math.PI * 2)
                ctx.fill()
            }
        }
    }

    /// One figure of the picked flight: its name on the left, the value on the right
    component Figure: RowLayout {
        property string label
        property string value

        Layout.fillWidth: true

        QGCLabel { text: parent.label; color: qgcPal.textSecondary }
        Item { Layout.fillWidth: true }
        QGCLabel { text: parent.value; font.family: ScreenTools.numericFontFamily; font.weight: Font.DemiBold }
    }
}
