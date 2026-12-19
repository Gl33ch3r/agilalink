import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts

import QGroundControl
import QGroundControl.AppSettings
import QGroundControl.Controls

/// Ctrl+K command search: flight actions, views, vehicle setup and settings pages from one text field.
/// Flight actions only open the usual slide-to-confirm; nothing moves the vehicle from here directly.
Popup {
    id: control

    property var _activeVehicle:    QGroundControl.multiVehicleManager.activeVehicle
    property var _guided:           globals.guidedControllerFlyView
    property int _matchCount:       0

    function _escape(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    /// Title with the first match of the query highlighted
    function _highlighted(title, query) {
        const at = query.length > 0 ? title.toLowerCase().indexOf(query) : -1
        if (at < 0) {
            return _escape(title)
        }
        return _escape(title.slice(0, at)) +
                "<font color=\"" + Qt.lighter(qgcPal.accent, 1.45) + "\"><b>" +
                _escape(title.slice(at, at + query.length)) + "</b></font>" +
                _escape(title.slice(at + query.length))
    }

    function _commands() {
        const commands = []
        const guided = control._guided
        if (control._activeVehicle && guided) {
            const group = qsTr("Flight actions")
            const add = (show, title, detail, icon, action) => {
                if (show) {
                    commands.push({ group: group, title: title, detail: detail, icon: icon, kind: "guided", action: action })
                }
            }
            add(guided.showRTL,          qsTr("Return to launch"), qsTr("Fly home"), "/qmlimages/ActionHome.svg", guided.actionRTL)
            add(guided.showPause,        qsTr("Pause"),            qsTr("Hold position"), "/qmlimages/ActionPause.svg", guided.actionPause)
            add(guided.showChangeAlt,    qsTr("Change altitude"),  "", "/qmlimages/ActionUp.svg", guided.actionChangeAlt)
            add(guided.showLand,         qsTr("Land here"),        "", "/qmlimages/ActionDown.svg", guided.actionLand)
            add(guided.showTakeoff,      qsTr("Takeoff"),          "", "/qmlimages/ActionUp.svg", guided.actionTakeoff)
            add(guided.showStartMission, qsTr("Start mission"),    "", "/qmlimages/NavPlan.svg", guided.actionStartMission)
            add(guided.showArm,          qsTr("Arm"),              "", "/qmlimages/Shield.svg", guided.actionArm)
            add(guided.showDisarm,       qsTr("Disarm"),           "", "/qmlimages/Shield.svg", guided.actionDisarm)
        }

        const views = qsTr("Views")
        commands.push({ group: views, title: qsTr("Operate"),       detail: qsTr("Fly or drive the vehicle"), icon: "/qmlimages/NavFly.svg", kind: "view", action: "fly" })
        commands.push({ group: views, title: qsTr("Plan"),          detail: "", icon: "/qmlimages/NavPlan.svg",     kind: "view", action: "plan" })
        commands.push({ group: views, title: qsTr("Vehicle setup"), detail: "", icon: "/qmlimages/NavSetup.svg",    kind: "view", action: "setup" })
        commands.push({ group: views, title: qsTr("Analyze"),       detail: "", icon: "/qmlimages/NavAnalyze.svg",  kind: "view", action: "analyze" })
        if (control._activeVehicle) {
            const setup = qsTr("Vehicle setup")
            const components = control._activeVehicle.autopilotPlugin.vehicleComponents
            for (let i = 0; i < components.length; i++) {
                if (components[i].setupSource.toString() !== "") {
                    commands.push({ group: setup, title: components[i].name, detail: setup, icon: "/qmlimages/NavSetup.svg",
                                    kind: "component", action: String(i) })
                }
            }
            commands.push({ group: setup, title: qsTr("Parameters"), detail: setup, icon: "/qmlimages/ListLines.svg",
                            kind: "view", action: "parameters" })
        }

        const settings = qsTr("Settings")
        for (let i = 0; i < settingsPagesModel.count; i++) {
            const page = settingsPagesModel.get(i)
            if (page && page.nameKey && page.nameKey !== "Divider") {
                commands.push({ group: settings, title: page.name, detail: qsTr("Application settings"),
                                icon: "/qmlimages/NavSettings.svg", kind: "settings", action: page.nameKey })
            }
        }
        return commands
    }

    function _refresh() {
        const query = searchField.text.trim().toLowerCase()
        resultsModel.clear()
        const commands = _commands()
        for (let i = 0; i < commands.length; i++) {
            const c = commands[i]
            if (query.length === 0 || c.title.toLowerCase().includes(query) || c.detail.toLowerCase().includes(query)) {
                c.richTitle = _highlighted(c.title, query)
                c.action = String(c.action)
                resultsModel.append(c)
            }
        }
        _matchCount = resultsModel.count
        resultsList.currentIndex = resultsModel.count > 0 ? 0 : -1
        resultsList.positionViewAtBeginning()
    }

    function _run(index) {
        if (index < 0 || index >= resultsModel.count) {
            return
        }
        const c = resultsModel.get(index)
        close()
        switch (c.kind) {
        case "guided":
            mainWindow.showFlyView()
            control._guided.confirmAction(Number(c.action))
            break
        case "view":
            switch (c.action) {
            case "fly":         mainWindow.showFlyView(); break
            case "plan":        mainWindow.showPlanView(); break
            case "setup":       mainWindow.showVehicleConfig(); break
            case "analyze":     mainWindow.showAnalyzeTool(); break
            case "parameters":  mainWindow.showVehicleConfigParametersPage(); break
            }
            break
        case "settings":
            mainWindow.showSettingsTool(c.action)
            break
        case "component":
            if (control._activeVehicle) {
                mainWindow.showVehicleComponentConfigPage(control._activeVehicle.autopilotPlugin.vehicleComponents[Number(c.action)])
            }
            break
        }
    }

    parent:         Overlay.overlay
    x:              Math.round((parent.width - width) / 2)
    y:              ScreenTools.defaultFontPixelHeight * 6.9
    width:          Math.min(ScreenTools.defaultFontPixelHeight * 38.75, parent.width - ScreenTools.defaultFontPixelHeight * 2)
    padding:        0
    modal:          true
    focus:          true
    closePolicy:    Popup.CloseOnEscape | Popup.CloseOnPressOutside

    onOpened: {
        searchField.text = ""
        _refresh()
        searchField.forceActiveFocus()
    }

    QGCPalette { id: qgcPal }

    SettingsPagesModel { id: settingsPagesModel }

    ListModel { id: resultsModel }

    Overlay.modal: Rectangle {
        color: Qt.alpha(qgcPal.window, 0.6)
    }

    background: Item {
        RectangularShadow {
            anchors.fill:   parent
            radius:         panel.radius
            blur:           ScreenTools.defaultFontPixelHeight * 4
            offset.y:       ScreenTools.defaultFontPixelHeight * 1.5
            color:          qgcPal.panelShadow
        }

        Rectangle {
            id:             panel
            anchors.fill:   parent
            radius:         ScreenTools.defaultFontPixelHeight * 1.125
            color:          Qt.alpha(qgcPal.windowPanel, 0.97)
            border.color:   qgcPal.glassBorder
        }
    }

    contentItem: ColumnLayout {
        spacing: 0

        RowLayout {
            Layout.fillWidth:       true
            Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 3.6
            Layout.leftMargin:      ScreenTools.defaultFontPixelHeight * 1.25
            Layout.rightMargin:     ScreenTools.defaultFontPixelHeight * 1.25
            spacing:                ScreenTools.defaultFontPixelHeight * 0.75

            QGCColoredImage {
                Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.1
                Layout.preferredHeight: Layout.preferredWidth
                sourceSize.height:      Layout.preferredHeight
                source:                 "/qmlimages/Search.svg"
                color:                  qgcPal.textSecondary
            }

            TextField {
                id:                 searchField
                objectName:         "commandPalette_search"
                Layout.fillWidth:   true
                placeholderText:    qsTr("Search or run a command")
                placeholderTextColor: qgcPal.textTertiary
                color:              qgcPal.textPrimary
                selectionColor:     qgcPal.accent
                font.family:        ScreenTools.normalFontFamily
                font.pointSize:     ScreenTools.defaultFontPointSize * 1.2
                background:         null
                leftPadding:        0

                onTextChanged: control._refresh()

                Keys.onDownPressed: resultsList.currentIndex = Math.min(resultsList.currentIndex + 1, resultsModel.count - 1)
                Keys.onUpPressed:   resultsList.currentIndex = Math.max(resultsList.currentIndex - 1, 0)
                Keys.onReturnPressed: control._run(resultsList.currentIndex)
                Keys.onEnterPressed:  control._run(resultsList.currentIndex)
            }

            KeyCap { text: qsTr("Esc") }
        }

        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: 1
            color:                  qgcPal.borderSubtle
        }

        ListView {
            id:                     resultsList
            objectName:             "commandPalette_results"
            Layout.fillWidth:       true
            Layout.preferredHeight: Math.min(contentHeight, ScreenTools.defaultFontPixelHeight * 22)
            Layout.topMargin:       ScreenTools.defaultFontPixelHeight * 0.5
            Layout.bottomMargin:    ScreenTools.defaultFontPixelHeight * 0.5
            Layout.leftMargin:      ScreenTools.defaultFontPixelHeight * 0.5
            Layout.rightMargin:     ScreenTools.defaultFontPixelHeight * 0.5
            clip:                   true
            model:                  resultsModel
            boundsBehavior:         Flickable.StopAtBounds
            highlightMoveDuration:  0
            visible:                control._matchCount > 0

            section.property: "group"
            section.delegate: QGCLabel {
                required property string section

                width:          ListView.view.width
                topPadding:     ScreenTools.defaultFontPixelHeight * 0.5
                bottomPadding:  ScreenTools.defaultFontPixelHeight * 0.35
                leftPadding:    ScreenTools.defaultFontPixelHeight * 0.75
                text:           section.toUpperCase()
                color:          qgcPal.textTertiary
                font.pointSize: ScreenTools.smallFontPointSize
                font.weight:    Font.DemiBold
                font.letterSpacing: ScreenTools.defaultFontPixelWidth * 0.06
            }

            delegate: Rectangle {
                id:     row

                required property int    index
                required property string richTitle
                required property string detail
                required property string icon

                readonly property bool _selected: ListView.isCurrentItem

                width:          ListView.view.width
                height:         ScreenTools.defaultFontPixelHeight * 3.1
                radius:         ScreenTools.defaultFontPixelHeight * 0.625
                color:          _selected ? Qt.alpha(qgcPal.accent, 0.16) : "transparent"
                border.color:   _selected ? Qt.alpha(qgcPal.accent, 0.35) : "transparent"

                RowLayout {
                    anchors.fill:           parent
                    anchors.leftMargin:     ScreenTools.defaultFontPixelHeight * 0.75
                    anchors.rightMargin:    ScreenTools.defaultFontPixelHeight * 0.75
                    spacing:                ScreenTools.defaultFontPixelHeight * 0.75

                    Rectangle {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.9
                        Layout.preferredHeight: Layout.preferredWidth
                        radius:                 ScreenTools.defaultFontPixelHeight * 0.55
                        color:                  qgcPal.windowCard
                        border.color:           row._selected ? "transparent" : qgcPal.borderSubtle
                        gradient:               row._selected ? selectedGradient : null

                        AccentGradient { id: selectedGradient }

                        QGCColoredImage {
                            anchors.centerIn:   parent
                            width:              parent.width * 0.5
                            height:             width
                            sourceSize.height:  height
                            source:             row.icon
                            color:              row._selected ? qgcPal.accentText : qgcPal.textPrimary
                        }
                    }

                    QGCLabel {
                        text:           row.richTitle
                        textFormat:     Text.StyledText
                        color:          qgcPal.textPrimary
                        font.pointSize: ScreenTools.defaultFontPointSize * 1.05
                    }

                    QGCLabel {
                        Layout.fillWidth:   true
                        text:               row.detail
                        color:              qgcPal.textTertiary
                        font.pointSize:     ScreenTools.smallFontPointSize
                        elide:              Text.ElideRight
                    }

                    KeyCap {
                        text:       qsTr("Enter")
                        visible:    row._selected
                    }
                }

                QGCMouseArea {
                    anchors.fill:   parent
                    hoverEnabled:   true
                    onEntered:      resultsList.currentIndex = row.index
                    onClicked:      control._run(row.index)
                }
            }
        }

        QGCLabel {
            Layout.fillWidth:       true
            Layout.margins:         ScreenTools.defaultFontPixelHeight * 1.25
            text:                   qsTr("No matching commands")
            color:                  qgcPal.textSecondary
            visible:                control._matchCount === 0
        }

        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: 1
            color:                  qgcPal.borderSubtle
        }

        RowLayout {
            Layout.fillWidth:       true
            Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2.75
            Layout.leftMargin:      ScreenTools.defaultFontPixelHeight * 1.25
            Layout.rightMargin:     ScreenTools.defaultFontPixelHeight * 1.25
            spacing:                ScreenTools.defaultFontPixelWidth * 0.6

            KeyCap { text: "↑" }
            KeyCap { text: "↓" }
            FooterLabel { text: qsTr("navigate") }
            KeyCap { text: qsTr("Enter"); Layout.leftMargin: ScreenTools.defaultFontPixelWidth }
            FooterLabel { text: qsTr("run") }
            FooterLabel {
                Layout.fillWidth:       true
                horizontalAlignment:    Text.AlignRight
                text:                   qsTr("Actions that move the vehicle ask for a slide to confirm")
                elide:                  Text.ElideLeft
            }
        }
    }

    component FooterLabel: QGCLabel {
        color:          qgcPal.textTertiary
        font.pointSize: ScreenTools.smallFontPointSize
    }
}
