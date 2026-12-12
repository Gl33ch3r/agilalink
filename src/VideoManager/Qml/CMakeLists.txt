# ============================================================================
# Video QML Module
# Video components shared by the Fly View, the toolbar and the camera controls.
# ============================================================================

qt_add_library(VideoManagerModule STATIC)

qt_add_qml_module(
    VideoManagerModule
    URI QGroundControl.VideoManager
    VERSION 1.0
    RESOURCE_PREFIX /qml
    QML_FILES
        CameraPinchZoom.qml
        NoVideoPlaceholder.qml
        OnScreenCameraTrackingController.qml
        TelemetryOverlayText.qml
        ThermalVideoOverlay.qml
        UVCControlSlider.qml
        VideoCaptureDevices.qml
        VideoCaptureFormat.qml
        VideoCapturePreview.qml
        VideoDecodingSettingsGroup.qml
        VideoDisplaySettingsGroup.qml
        VideoGridLines.qml
        VideoSourcesPanel.qml
        VideoSourceCards.qml
        VideoSourceStats.qml
        VideoStatusLabel.qml
        VideoStreamFormat.js
        VideoStreamOutput.qml
        VideoStreamSettingsGroup.qml
        VideoStreamStatsGroup.qml
        VideoTile.qml
        VideoTiles.qml
        VideoView.qml
    RESOURCES
        Shaders/deinterlace.frag.qsb
    NO_PLUGIN
)
