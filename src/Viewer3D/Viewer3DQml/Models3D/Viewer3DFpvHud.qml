import QtQuick

import QGroundControl
import QGroundControl.Controls

/// Head-up display over the first-person view: the horizon and a pitch ladder where the camera sees them, a
/// reticle, and speed, height, heading and mode in the user's units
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

    HudReadout {
        objectName: "viewer3DFpvHeading"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: parent.height * 0.22
        label: qsTr("HDG")
        value: root.vehicle ? Math.round(root.vehicle.heading.rawValue).toString().padStart(3, "0") + "°" : "--"
    }

    Column {
        anchors.right: parent.horizontalCenter
        anchors.rightMargin: parent.width * 0.18
        anchors.verticalCenter: parent.verticalCenter
        spacing: ScreenTools.defaultFontPixelHeight / 2

        HudReadout { label: qsTr("AS"); value: root._factText(root.vehicle ? root.vehicle.airSpeed : null) }
        HudReadout { label: qsTr("GS"); value: root._factText(root.vehicle ? root.vehicle.groundSpeed : null) }
    }

    Column {
        anchors.left: parent.horizontalCenter
        anchors.leftMargin: parent.width * 0.18
        anchors.verticalCenter: parent.verticalCenter
        spacing: ScreenTools.defaultFontPixelHeight / 2

        HudReadout { label: qsTr("ALT"); value: root._factText(root.vehicle ? root.vehicle.altitudeRelative : null) }
        HudReadout { label: qsTr("V/S"); value: root._factText(root.vehicle ? root.vehicle.climbRate : null) }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.25
        spacing: ScreenTools.defaultFontPixelWidth * 4

        HudReadout { label: qsTr("MODE"); value: root.vehicle ? root.vehicle.flightMode : "--" }
        HudReadout { label: qsTr("CAM"); value: Math.round(root.cameraPitch) + "°" }
        HudReadout { label: qsTr("HOME"); value: root._factText(root.vehicle ? root.vehicle.distanceToHome : null) }
    }
}
