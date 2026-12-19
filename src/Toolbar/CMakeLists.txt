qt_add_library(ToolbarModule STATIC)

qt_add_qml_module(
    ToolbarModule
    URI QGroundControl.Toolbar
    VERSION 1.0
    RESOURCE_PREFIX /qml
    QML_FILES
        ArmedIndicator.qml
        BatteryIndicator.qml
        CommandPalette.qml
        EscIndicator.qml
        EscIndicatorPage.qml
        FlightModeIndicator.qml
        FlightModeMenuIndicator.qml
        FlyViewToolBarIndicators.qml
        GCSControlIndicator.qml
        GimbalIndicator.qml
        GPSIndicator.qml
        GPSIndicatorPage.qml
        JoystickIndicator.qml
        MainStatusChecklistHost.qml
        MainStatusIndicator.qml
        MainStatusIndicatorOfflinePage.qml
        MainToolBar.qml
        ModeIndicator.qml
        MultiVehicleSelector.qml
        NavRail.qml
        ParameterDownloadProgress.qml
        RCRSSIIndicator.qml
        RemoteIDIndicator.qml
        RemoteIDIndicatorPage.qml
        SelectViewDropdown.qml
        SeverityPill.qml
        SignalStrength.qml
        StatusPill.qml
        TelemetryRSSIIndicator.qml
        ToolbarReadout.qml
        ToolbarValueLabel.qml
        VehicleMessageList.qml
        VideoStreamIndicator.qml
    NO_PLUGIN
)

qt_add_resources(
    ${CMAKE_PROJECT_NAME} toolbar_resources
    PREFIX "/res"
    BASE "${CMAKE_SOURCE_DIR}/resources"
    FILES
        "${CMAKE_SOURCE_DIR}/resources/FlyingPaperPlane.svg"
        "${CMAKE_SOURCE_DIR}/resources/GearWithPaperPlane.svg"
        "${CMAKE_SOURCE_DIR}/resources/OpenDoor.svg"
)

qt_add_resources(
    ${CMAKE_PROJECT_NAME} toolbar_qmlimages
    PREFIX "/qmlimages"
    BASE "${CMAKE_SOURCE_DIR}/src/Toolbar/Images"
    FILES
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/ActionDown.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/ActionHome.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/ActionPause.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/ActionUp.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Check.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/ChevronRight.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/FileDoc.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/ListLines.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/NavAnalyze.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/NavExit.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/NavFly.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/NavPlan.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/NavSettings.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/NavSetup.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/NavTrain.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Pin.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Search.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Shield.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/VideoFullScreen.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/VideoGrid.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/VideoHdmi.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/VideoNoSignal.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/VideoOff.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/VideoPhoto.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/VideoRecord.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/VideoStream.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/VideoSwap.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Set3D.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetADSB.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetAppearance.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetAudio.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetCheck.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetCommLinks.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetCpu.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetDebug.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetFlyView.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetFolder.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetGNSS.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetGeneral.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetHelp.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetLayers.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetLogging.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetMaps.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetMinus.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetMockLink.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetMore.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetPalette.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetPlanView.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetPlay.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetPlus.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetRTK.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetRemoteID.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetTelemetry.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetUnits.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetVehicle.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetVideo.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/SetWarning.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Analyze.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Armed.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Battery.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/BatteryGreen.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/BatteryYellowGreen.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/BatteryYellow.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/BatteryOrange.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/BatteryCritical.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/BatteryEMERGENCY.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/CameraIcon.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Connect.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Disarmed.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Disconnect.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/EscIndicator.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Gears.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Hamburger.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/HamburgerThin.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Joystick.png"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Megaphone.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/PaperPlane.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Plan.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Quad.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/RC.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/RidEmergencyBackgroundHighlight.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/RidEmergencyBackground.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/RidFlagBackgroundGreen.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/RidFlagBackgroundRed.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/RidIconManNoID.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/RidIconMan.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/RidIconText.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/roi.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Signal0.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Signal100.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Signal20.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Signal40.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Signal60.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Signal80.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/TelemRSSI.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/TrackingIcon.svg"
        "${CMAKE_SOURCE_DIR}/src/Toolbar/Images/Yield.svg"
)

qt_add_resources(
    ${CMAKE_PROJECT_NAME} toolbar_gcscontrol_resources
    PREFIX "/gcscontrolIndicator"
    BASE "${CMAKE_SOURCE_DIR}/resources/gcscontrolIndicator"
    FILES
        "${CMAKE_SOURCE_DIR}/resources/gcscontrolIndicator/gcscontrol_device.svg"
        "${CMAKE_SOURCE_DIR}/resources/gcscontrolIndicator/gcscontrol_gcs.svg"
        "${CMAKE_SOURCE_DIR}/resources/gcscontrolIndicator/gcscontrol_line.svg"
)
