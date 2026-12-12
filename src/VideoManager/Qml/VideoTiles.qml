pragma ComponentBehavior: Bound

import QtQuick

import QGroundControl
import QGroundControl.Controls

// The video sources that play beside the main picture, in tiles: the USB camera or the stream it took the main
// picture from, then the other streams of the vehicle's cameras. The tiles are laid out as the tile layout setting
// says, in a row, a column or a two-column grid, and share the room they are given, which they tell the manager: the
// manager plays no more sources in tiles than fit at a tile's least size, and none before the tiles have told.
Grid {
    id: root

    /// The manager whose sources in tiles are shown.
    property VideoManager videoManager: QGroundControl.videoManager
    /// The width the tiles may take.
    property real maximumWidth: 0
    /// The height the tiles may take, for a column or a grid.
    property real maximumHeight: ScreenTools.defaultFontPixelHeight * 30
    /// Whether the tiles are on display: not in a view without room for them, whose sources then play nowhere.
    property bool shown: true
    /// How long, in milliseconds, tiles that are no longer shown leave the manager with the room they had.
    property int hiddenGrace: root.videoManager.idleSourceGraceMs
    /// Whether tiles that are no longer shown give their room back once the grace period is over. False while other
    /// tiles, as those beside the picture-in-picture, are shown in their place and tell the manager their room.
    property bool releaseWhenHidden: true
    /// The arrangement, as the videoTileLayout setting's values.
    property int layout: QGroundControl.settingsManager.videoSettings.videoTileLayout.rawValue
    /// The size, as the videoTileSize setting's values: small, medium or large.
    property int tileSize: QGroundControl.settingsManager.videoSettings.videoTileSize.rawValue

    /// The least width of a tile: a smaller picture shows nothing.
    readonly property real minimumTileWidth: ScreenTools.defaultFontPixelHeight * 4 * root._tileAspectRatio

    readonly property int _tileCount: root.videoManager.tileCount
    // Wide-screen tiles, small enough to leave the main picture in view, and smaller where there is less room.
    readonly property real _tileAspectRatio: 16 / 9
    readonly property real _minimumTileHeight: root.minimumTileWidth / root._tileAspectRatio
    readonly property real _largestTileWidth: ScreenTools.defaultFontPixelHeight * [6, 8, 11][Math.max(0, Math.min(2, root.tileSize))]
                                              * root._tileAspectRatio
    readonly property bool _hidden: root.layout === VideoSettings.TileLayoutHidden
    readonly property bool _column: root.layout === VideoSettings.TileLayoutColumn
    readonly property bool _grid: root.layout === VideoSettings.TileLayoutGrid
    // A grid has two columns where two tiles of the least size fit side by side.
    readonly property int _gridColumns: (root.maximumWidth >= (2 * root.minimumTileWidth) + root.spacing) ? 2 : 1
    readonly property int _fitAcross: Math.max(0, Math.floor((root.maximumWidth + root.spacing)
                                                             / (root.minimumTileWidth + root.spacing)))
    readonly property int _fitDown: Math.max(0, Math.floor((root.maximumHeight + root.spacing)
                                                           / (root._minimumTileHeight + root.spacing)))
    readonly property int _room: root._hidden ? 0
                                              : (root._column ? (root._fitAcross > 0 ? root._fitDown : 0)
                                                              : (root._grid ? root._gridColumns * root._fitDown
                                                                            : root._fitAcross))
    readonly property int _columnCount: root._column ? 1 : (root._grid ? Math.min(root._gridColumns, Math.max(1, root._tileCount))
                                                                      : Math.max(1, root._tileCount))
    readonly property int _rowCount: Math.max(1, Math.ceil(root._tileCount / root._columnCount))
    readonly property real _tileWidth: root._tileCount === 0 ? 0
        : Math.max(0, Math.min(root._largestTileWidth,
                               (root.maximumWidth - (root.spacing * (root._columnCount - 1))) / root._columnCount,
                               root._row ? Number.POSITIVE_INFINITY
                                         : ((root.maximumHeight - (root.spacing * (root._rowCount - 1))) / root._rowCount)
                                           * root._tileAspectRatio))
    readonly property bool _row: !root._column && !root._grid

    columns:    root._columnCount
    spacing:    ScreenTools.defaultFontPixelWidth
    visible:    root.shown && !root._hidden

    // Tiles that are shown tell the manager their room. Hidden ones leave it with the room they had: their sources stay
    // as they are for tiles that are soon back, as when the video changes places with the map and back.
    Binding {
        target:         root.videoManager
        property:       "tileRoom"
        value:          root._room
        when:           root.shown
        restoreMode:    Binding.RestoreNone
    }

    // Out of view for longer, the tiles have no room: their sources go, so that nothing is fetched for tiles nobody
    // sees.
    Timer {
        interval:       root.hiddenGrace
        running:        !root.shown && root.releaseWhenHidden
        onTriggered:    root.videoManager.tileRoom = 0
    }

    Repeater {
        model: root.videoManager.sources

        Loader {
            id: tileLoader

            required property VideoStreamController modelData

            active:     tileLoader.modelData.tile
            // The loader of a source that has no tile would still take a place in the layout.
            visible:    tileLoader.modelData.tile

            sourceComponent: VideoTile {
                source:         tileLoader.modelData
                videoManager:   root.videoManager
                shown:          root.shown
                width:          root._tileWidth
                height:         width / root._tileAspectRatio
            }
        }
    }
}
