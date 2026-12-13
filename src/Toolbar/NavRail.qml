import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Icon rail down the left edge of the window: the logo menu, the main views and settings
Rectangle {
    id: control

    property bool compact: false   ///< Slimmer rail for narrow windows
    property bool floating: false  ///< A glass panel over a full-window view, in place of a solid edge

    readonly property real _buttonSize: ScreenTools.defaultFontPixelHeight * (compact ? 2.4 : 2.75)

    implicitWidth:  ScreenTools.defaultFontPixelHeight * (compact ? 3.4 : (floating ? 3.9 : 4.5))
    color:          floating ? qgcPal.glassStrong : qgcPal.window
    radius:         floating ? ScreenTools.defaultFontPixelHeight * 1.125 : 0
    border.color:   floating ? qgcPal.glassBorder : "transparent"
    border.width:   floating ? 1 : 0

    QGCPalette { id: qgcPal }

    Rectangle {
        anchors.top:    parent.top
        anchors.bottom: parent.bottom
        anchors.right:  parent.right
        width:          1
        color:          qgcPal.borderSubtle
        visible:        !control.floating
    }

    ColumnLayout {
        anchors.fill:           parent
        anchors.topMargin:      ScreenTools.defaultFontPixelHeight * (control.floating ? 0.625 : 1)
        anchors.bottomMargin:   ScreenTools.defaultFontPixelHeight * (control.floating ? 0.625 : 1)
        spacing:                ScreenTools.defaultFontPixelHeight * 0.375

        // Logo: opens the full tool menu
        Rectangle {
            Layout.alignment:       Qt.AlignHCenter
            Layout.bottomMargin:    ScreenTools.defaultFontPixelHeight * 0.875
            Layout.preferredWidth:  control._buttonSize
            Layout.preferredHeight: Layout.preferredWidth
            radius:                 ScreenTools.defaultFontPixelHeight * 0.75
            gradient:               AccentGradient { }

            QGCColoredImage {
                anchors.centerIn:   parent
                width:              parent.width * 0.56
                height:             width
                sourceSize.height:  height
                source:             "/res/QGCLogoWhite"
                fillMode:           Image.PreserveAspectFit
                color:              qgcPal.accentText
            }

            Rectangle {
                objectName:     "toolbar_qgcUpdateAvailableBadge"
                anchors.top:    parent.top
                anchors.right:  parent.right
                anchors.margins: -width * 0.3
                width:          ScreenTools.defaultFontPixelHeight * 0.75
                height:         width
                radius:         width / 2
                color:          qgcPal.colorBlue
                border.color:   qgcPal.window
                border.width:   2
                visible:        QGroundControl.newStableVersion !== ""
            }

            QGCMouseArea {
                objectName:     "toolbar_qgcLogo"
                anchors.fill:   parent
                onClicked:      mainWindow.showToolSelectDialog()
            }
        }

        RailButton { view: "fly";     text: qsTr("Fly");            iconSource: "/qmlimages/NavFly.svg" }
        RailButton { view: "plan";    text: qsTr("Plan");           iconSource: "/qmlimages/NavPlan.svg" }
        RailButton { view: "setup";   text: qsTr("Vehicle setup");  iconSource: "/qmlimages/NavSetup.svg" }
        RailButton { view: "analyze"; text: qsTr("Analyze");        iconSource: "/qmlimages/NavAnalyze.svg" }

        Item { Layout.fillHeight: true }

        RailButton { view: "settings"; text: qsTr("Application settings"); iconSource: "/qmlimages/NavSettings.svg" }
    }

    component RailButton: Item {
        id: railButton

        required property string view
        required property string text
        required property string iconSource

        readonly property bool _selected: mainWindow.activeView === view

        objectName:             "navRail_" + view
        Layout.alignment:       Qt.AlignHCenter
        Layout.preferredWidth:  control._buttonSize
        Layout.preferredHeight: control._buttonSize
        Accessible.role:        Accessible.Button
        Accessible.name:        text

        // Selection marker hugging the rail's left edge
        Rectangle {
            x:                      -(control.width - control._buttonSize) / 2
            anchors.verticalCenter: parent.verticalCenter
            width:                  ScreenTools.defaultFontPixelHeight * 0.19
            height:                 parent.height * 0.45
            radius:                 width / 2
            visible:                railButton._selected && !control.floating
            gradient:               AccentGradient { orientation: Gradient.Vertical }
        }

        Rectangle {
            anchors.fill:   parent
            radius:         ScreenTools.defaultFontPixelHeight * 0.75
            color:          railButton._selected ? qgcPal.windowInset : (mouseArea.containsMouse ? qgcPal.windowCard : "transparent")
            border.color:   railButton._selected ? qgcPal.glassBorder : "transparent"
        }

        QGCColoredImage {
            anchors.centerIn:   parent
            width:              ScreenTools.defaultFontPixelHeight * 1.25
            height:             width
            sourceSize.height:  height
            source:             railButton.iconSource
            color:              railButton._selected || mouseArea.containsMouse ? qgcPal.textPrimary : qgcPal.textSecondary
        }

        QGCMouseArea {
            id:             mouseArea
            anchors.fill:   parent
            hoverEnabled:   true
            onClicked: {
                if (railButton._selected || !mainWindow.allowViewSwitch()) {
                    return
                }
                switch (railButton.view) {
                case "fly":         mainWindow.showFlyView(); break
                case "plan":        mainWindow.showPlanView(); break
                case "setup":       mainWindow.showVehicleConfig(); break
                case "analyze":     mainWindow.showAnalyzeTool(); break
                case "settings":    mainWindow.showSettingsTool(); break
                }
            }
        }

        ToolTip.visible:    mouseArea.containsMouse
        ToolTip.delay:      500
        ToolTip.text:       railButton.text
    }
}
