import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// Telemetry link quality: share of MAVLink messages received, with radio RSSI details when a radio reports them
Item {
    id:             control
    objectName:     "toolbar_telemetryRSSIIndicator"
    anchors.top:    parent.top
    anchors.bottom: parent.bottom
    width:          linkReadout.implicitWidth

    property bool showIndicator: !!_activeVehicle

    property var  _activeVehicle:   QGroundControl.multiVehicleManager.activeVehicle
    property var  _radioStatus:     _activeVehicle ? _activeVehicle.radioStatus : null
    property bool _hasTelemetry:    !!_radioStatus && _radioStatus.lrssi.rawValue !== 0
    property bool _commLost:        _activeVehicle ? _activeVehicle.vehicleLinkManager.communicationLost : false
    property real _linkQuality:     _activeVehicle ? Math.max(0, 100 - _activeVehicle.mavlinkLossPercent) : 0
    property color _linkColor:      _commLost ? qgcPal.colorRed
                                    : _linkQuality >= 95 ? qgcPal.colorGreen
                                    : _linkQuality >= 80 ? qgcPal.colorOrange : qgcPal.colorRed

    QGCPalette { id: qgcPal }

    ToolbarReadout {
        id:                     linkReadout
        anchors.verticalCenter: parent.verticalCenter
        label:                  qsTr("Telemetry link")

        FixStatusDot {
            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 0.55
            Layout.preferredHeight: Layout.preferredWidth
            statusColor:            control._linkColor
        }

        ToolbarValueLabel {
            text:   control._commLost ? qsTr("Lost") : qsTr("%1%").arg(Math.round(control._linkQuality))
            color:  control._commLost ? qgcPal.colorRed : qgcPal.textPrimary
        }
    }

    MouseArea {
        anchors.fill:   parent
        onClicked:      mainWindow.showIndicatorDrawer(telemRSSIInfoPage, control)
    }

    Component {
        id: telemRSSIInfoPage

        ToolIndicatorPage {
            showExpand: false

            contentComponent: QGCGroupBox {
                heading: qsTr("Telemetry Link")

                LabelledLabel {
                    label:      qsTr("Messages received:")
                    labelText:  qsTr("%1%").arg(Math.round(control._linkQuality))
                }

                LabelledLabel {
                    label:      qsTr("Messages lost:")
                    labelText:  _activeVehicle ? _activeVehicle.messagesLost : 0
                }

                LabelledLabel {
                    visible:    control._hasTelemetry
                    label:      qsTr("Local RSSI:")
                    labelText:  _radioStatus.lrssi.rawValue + " " + qsTr("dBm")
                }

                LabelledLabel {
                    visible:    control._hasTelemetry
                    label:      qsTr("Remote RSSI:")
                    labelText:  _radioStatus.rrssi.rawValue + " " + qsTr("dBm")
                }

                LabelledLabel {
                    visible:    control._hasTelemetry
                    label:      qsTr("RX Errors:")
                    labelText:  _radioStatus.rxErrors.rawValue
                }

                LabelledLabel {
                    visible:    control._hasTelemetry
                    label:      qsTr("Errors Fixed:")
                    labelText:  _radioStatus.fixed.rawValue
                }

                LabelledLabel {
                    visible:    control._hasTelemetry
                    label:      qsTr("TX Buffer:")
                    labelText:  _radioStatus.txBuffer.rawValue
                }

                LabelledLabel {
                    visible:    control._hasTelemetry
                    label:      qsTr("Local Noise:")
                    labelText:  _radioStatus.lNoise.rawValue
                }

                LabelledLabel {
                    visible:    control._hasTelemetry
                    label:      qsTr("Remote Noise:")
                    labelText:  _radioStatus.rNoise.rawValue
                }
            }
        }
    }
}
