import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView
import QGroundControl.FlightMap
import QGroundControl.GeoMap
import QGroundControl.Viewer3D

ColumnLayout {
    property var mapControl

    spacing: ScreenTools.defaultFontPixelHeight / 2

    HeadingDial {
        Layout.alignment:       Qt.AlignRight
        Layout.preferredWidth:  implicitWidth
        Layout.preferredHeight: implicitHeight
    }

    // Google Earth-style camera controls, GeoMap engine only
    GeoMapControls {
        Layout.alignment:   Qt.AlignRight
        geoMap:             mapControl && mapControl.geoMap ? mapControl.geoMap : null
        visible:            !!geoMap && !ScreenTools.isTinyScreen && QGCViewer3DManager.displayMode !== QGCViewer3DManager.View3D &&
                            mapControl.pipState.state === mapControl.pipState.fullState
    }

    TerrainProgress {
        Layout.fillWidth: true
    }

    // We use a Loader to load the photoVideoControlComponent only when we have an active vehicle and a camera manager.
    // This make it easier to implement PhotoVideoControl without having to check for the mavlink camera
    // to be null all over the place
    Loader {
        id:                 photoVideoControlLoader
        Layout.alignment:   Qt.AlignRight
        sourceComponent:    globals.activeVehicle && globals.activeVehicle.cameraManager ? photoVideoControlComponent : undefined

        Component {
            id: photoVideoControlComponent

            PhotoVideoControl {
            }
        }
    }
}
