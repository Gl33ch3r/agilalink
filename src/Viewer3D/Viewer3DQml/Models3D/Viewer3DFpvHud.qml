import QtQuick

import QGroundControl
import QGroundControl.Controls

/// Head-up display over the first-person view: the horizon and a pitch ladder where the camera sees them, a
/// reticle, speed and altitude tapes, a heading tape, and the mode in the user's units
Item {
    id: root

    property var vehicle: null
    /// Where the camera looks against the horizon, degrees, up positive
    property real cameraPitch: 0
    /// How far the camera is rolled, degrees, right positive
    property real cameraRoll: 0
    /// Vertical field of view, degrees
    property real fieldOfView: 60

    readonly property real _pixelsPerDegree: height / fieldOfView
    readonly property color _hudColor: qgcPal.colorGreen
    readonly property real _lineWidth: Math.max(1, ScreenTools.defaultFontPixelHeight / 10)
    readonly property real _tapeHeight: Math.min(height * 0.5, ScreenTools.defaultFontPixelHeight * 20)
    readonly property real _tapeWidth: ScreenTools.defaultFontPixelWidth * 9
    readonly property real _heading: vehicle ? vehicle.heading.rawValue : NaN
    readonly property bool _aircraft: !!vehicle && (vehicle.fixedWing || vehicle.vtol)

    function _factText(fact) {
        return fact ? fact.valueString + " " + fact.units : "--";
    }

    objectName: "viewer3DFpvHud"
    clip: true

    QGCPalette { id: qgcPal }

    // Horizon and pitch ladder, turning with the camera's roll
    Item {
        anchors.centerIn: parent
        width: Math.hypot(root.width, root.height)
        height: width
        rotation: -root.cameraRoll

        Repeater {
            model: 19  // -90 to 90 degrees every 10

            Item {
                required property int index

                readonly property int degrees: (index - 9) * 10

                width: parent.width
                height: ScreenTools.defaultFontPixelHeight
                // The horizon sits above the middle when the camera looks down
                y: parent.height / 2 + (root.cameraPitch - degrees) * root._pixelsPerDegree - height / 2
                visible: Math.abs(root.cameraPitch - degrees) < root.fieldOfView / 2 + 10

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.degrees === 0 ? root.width * 0.8 : ScreenTools.defaultFontPixelWidth * 14
                    height: root._lineWidth
                    color: root._hudColor
                    opacity: parent.degrees === 0 ? 0.9 : 0.6
                }

                QGCLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.horizontalCenter
                    anchors.leftMargin: ScreenTools.defaultFontPixelWidth * 7.5
                    text: parent.degrees
                    color: root._hudColor
                    visible: parent.degrees !== 0
                    font.pointSize: ScreenTools.smallFontPointSize
                }
            }
        }
    }

    // Reticle
    Item {
        anchors.centerIn: parent
        width: ScreenTools.defaultFontPixelHeight * 3
        height: width

        Rectangle { anchors.centerIn: parent; width: parent.width; height: root._lineWidth; color: root._hudColor }
        Rectangle { anchors.centerIn: parent; width: root._lineWidth; height: parent.height; color: root._hudColor }
        Rectangle {
            anchors.centerIn: parent
            width: parent.width / 3
            height: width
            radius: width / 2
            color: "transparent"
            border.color: root._hudColor
            border.width: root._lineWidth
        }
    }

    component HudReadout: Column {
        property string label
        property string value

        QGCLabel { text: parent.label; color: root._hudColor; font.pointSize: ScreenTools.smallFontPointSize }
        QGCLabel { text: parent.value; color: root._hudColor; font.bold: true; font.pointSize: ScreenTools.mediumFontPointSize }
    }

    /// A scale that slides past a boxed reading: vertical for speed and altitude, horizontal for heading
    component HudTape: Item {
        id: tape

        property real value: NaN
        property real step: 10              ///< Value between labelled marks
        property real pixelsPerStep: ScreenTools.defaultFontPixelHeight * 2.4
        property bool vertical: true
        property bool labelsLeft: true      ///< Vertical tapes: labels on the left of the line
        property bool wrap360: false        ///< Heading: labels wrap to 0-359

        readonly property bool _valid: !isNaN(value)
        readonly property real _length: vertical ? height : width
        readonly property int _marks: Math.ceil(_length / pixelsPerStep) + 2
        readonly property real _first: _valid ? Math.floor(value / step) * step - Math.floor(_marks / 2) * step : 0

        clip: true

        // The line the marks hang from
        Rectangle {
            x: tape.vertical ? (tape.labelsLeft ? tape.width - width : 0) : 0
            y: tape.vertical ? 0 : tape.height - height
            width: tape.vertical ? root._lineWidth : tape.width
            height: tape.vertical ? tape.height : root._lineWidth
            color: root._hudColor
            opacity: 0.8
        }

        Repeater {
            model: tape._valid ? tape._marks : 0

            Item {
                id: mark

                required property int index

                readonly property real _markValue: tape._first + index * tape.step
                readonly property real _offset: tape._length / 2 + (tape.vertical ? -1 : 1) * (_markValue - tape.value) / tape.step * tape.pixelsPerStep

                x: tape.vertical ? 0 : _offset - width / 2
                y: tape.vertical ? _offset - height / 2 : 0
                width: tape.vertical ? tape.width : ScreenTools.defaultFontPixelWidth * 8
                height: tape.vertical ? ScreenTools.defaultFontPixelHeight : tape.height

                Rectangle {
                    x: tape.vertical ? (tape.labelsLeft ? mark.width - width : 0) : (mark.width - width) / 2
                    y: tape.vertical ? (mark.height - height) / 2 : mark.height - height
                    width: tape.vertical ? ScreenTools.defaultFontPixelWidth * 1.2 : root._lineWidth
                    height: tape.vertical ? root._lineWidth : ScreenTools.defaultFontPixelHeight * 0.5
                    color: root._hudColor
                }

                QGCLabel {
                    x: tape.vertical ? (tape.labelsLeft ? mark.width - width - ScreenTools.defaultFontPixelWidth * 1.8
                                                        : ScreenTools.defaultFontPixelWidth * 1.8)
                                     : (mark.width - width) / 2
                    y: tape.vertical ? (mark.height - height) / 2 : 0
                    text: {
                        const v = Math.round(mark._markValue);
                        return tape.wrap360 ? (((v % 360) + 360) % 360).toString().padStart(3, "0") : v.toString();
                    }
                    color: root._hudColor
                    font.family: ScreenTools.numericFontFamily
                    font.pointSize: ScreenTools.smallFontPointSize
                }
            }
        }
    }

    /// The boxed current reading over a tape
    component HudBox: Rectangle {
        id: box

        property string text

        width: boxLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 2
        height: boxLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.4
        radius: ScreenTools.defaultFontPixelHeight * 0.25
        color: Qt.alpha("black", 0.6)
        border.color: root._hudColor
        border.width: root._lineWidth

        QGCLabel {
            id: boxLabel

            anchors.centerIn: parent
            text: box.text
            color: "white"
            font.family: ScreenTools.numericFontFamily
            font.bold: true
            font.pointSize: ScreenTools.mediumFontPointSize
        }
    }

    // Heading tape across the top
    Item {
        objectName: "viewer3DFpvHeading"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: parent.height * 0.14
        width: Math.min(parent.width * 0.5, ScreenTools.defaultFontPixelWidth * 60)
        height: ScreenTools.defaultFontPixelHeight * 2

        HudTape {
            anchors.fill: parent
            vertical: false
            wrap360: true
            step: 15
            pixelsPerStep: ScreenTools.defaultFontPixelWidth * 9
            value: root._heading
        }

        HudBox {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.top
            text: isNaN(root._heading) ? "--" : Math.round((root._heading + 360) % 360).toString().padStart(3, "0") + "°"
        }
    }

    // Speed tape on the left: airspeed for aircraft, ground speed otherwise
    Item {
        id: speedTape

        readonly property var _fact: root.vehicle ? (root._aircraft ? root.vehicle.airSpeed : root.vehicle.groundSpeed) : null

        objectName: "viewer3DFpvSpeedTape"
        anchors.right: parent.horizontalCenter
        anchors.rightMargin: parent.width * 0.2
        anchors.verticalCenter: parent.verticalCenter
        width: root._tapeWidth
        height: root._tapeHeight

        HudTape {
            anchors.fill: parent
            labelsLeft: true
            step: 2
            value: speedTape._fact ? speedTape._fact.value : NaN
        }

        HudBox {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: speedTape._fact && !isNaN(speedTape._fact.value) ? Number(speedTape._fact.value).toFixed(1) : "--"
        }

        QGCLabel {
            anchors.right: parent.right
            anchors.bottom: parent.top
            text: (root._aircraft ? qsTr("AS") : qsTr("GS")) + " " + QGroundControl.unitsConversion.appSettingsSpeedUnitsString
            color: root._hudColor
            font.pointSize: ScreenTools.smallFontPointSize
        }

        QGCLabel {
            anchors.right: parent.right
            anchors.top: parent.bottom
            text: root._aircraft ? qsTr("GS %1").arg(root._factText(root.vehicle.groundSpeed)) : ""
            color: root._hudColor
            font.pointSize: ScreenTools.smallFontPointSize
        }
    }

    // Altitude tape on the right, with the climb rate under it
    Item {
        id: altitudeTape

        readonly property var _fact: root.vehicle ? root.vehicle.altitudeRelative : null

        objectName: "viewer3DFpvAltitudeTape"
        anchors.left: parent.horizontalCenter
        anchors.leftMargin: parent.width * 0.2
        anchors.verticalCenter: parent.verticalCenter
        width: root._tapeWidth
        height: root._tapeHeight

        HudTape {
            anchors.fill: parent
            labelsLeft: false
            step: 10
            value: altitudeTape._fact ? altitudeTape._fact.value : NaN
        }

        HudBox {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: altitudeTape._fact && !isNaN(altitudeTape._fact.value) ? Number(altitudeTape._fact.value).toFixed(0) : "--"
        }

        QGCLabel {
            anchors.left: parent.left
            anchors.bottom: parent.top
            text: qsTr("ALT %1").arg(altitudeTape._fact ? altitudeTape._fact.units : "")
            color: root._hudColor
            font.pointSize: ScreenTools.smallFontPointSize
        }

        QGCLabel {
            anchors.left: parent.left
            anchors.top: parent.bottom
            text: qsTr("V/S %1").arg(root._factText(root.vehicle ? root.vehicle.climbRate : null))
            color: root._hudColor
            font.pointSize: ScreenTools.smallFontPointSize
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.22
        spacing: ScreenTools.defaultFontPixelWidth * 4

        HudReadout { label: qsTr("MODE"); value: root.vehicle ? root.vehicle.flightMode : "--" }
        HudReadout { label: qsTr("CAM"); value: Math.round(root.cameraPitch) + "°" }
        HudReadout { label: qsTr("HOME"); value: root._factText(root.vehicle ? root.vehicle.distanceToHome : null) }
    }
}
