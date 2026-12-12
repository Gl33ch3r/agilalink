#pragma once

#include <QtGui/qrgb.h>

#include "MapProvider.h"

class QImage;

class ElevationProvider : public MapProvider
{
protected:
    ElevationProvider(const QString &mapName, const QString &referrer, const QString &imageFormat, quint32 averageSize,
                      MapProvider::MapStyle mapType)
        : MapProvider(
            mapName,
            referrer,
            imageFormat,
            averageSize,
            mapType) {}

public:
    bool isElevationProvider() const final { return true; }
    virtual QByteArray serialize(const QByteArray &image) const = 0;

    /// @a body decoded as a tile of this provider: null unless it is a PNG of tileSizePixels() square
    QImage decodeTile(const QByteArray &body) const;
    /// The height in meters one pixel of this provider's tiles encodes
    virtual double heightAt(QRgb pixel) const = 0;
    /// The highest zoom the provider serves: deeper tiles are read from their ancestor at this zoom
    virtual int maxZoom() const = 0;
    virtual int tileSizePixels() const { return 256; }
};

/// \brief QGC's own terrain pyramid: Copernicus GLO-30 (GLO-90 where GLO-30 has no cell) as
/// terrarium PNG tiles, zooms 0-13, built by tools/terrain (see its README).
/// The tiles are updated in place when the generator is fixed. tilejson.json carries the data
/// version, which TerrainDataMonitor follows to discard cached tiles that were replaced.
/// Standard slippy z/x/y tiles; height = (R*256 + G + B/256) - 32768 meters.
/// GeoMap renders from it, terrain heights are read from its highest zoom (TerrainElevation), and
/// the elevation of an offline tile set is this provider's tiles at every zoom.
class QGCTerrainElevationProvider : public ElevationProvider
{
public:
    QGCTerrainElevationProvider()
        : ElevationProvider(kProviderKey, kProviderURL, QStringLiteral("png"), kAvgElevSize, MapProvider::TerrainMap)
    {}

    /// Tiles are stored as-is: the terrarium PNG is already the cache format. A body that does not
    /// decode to a tile, such as the sign-in page of a captive portal or a truncated transfer, is
    /// refused: nothing could use it.
    QByteArray serialize(const QByteArray& image) const final;

    /// @a body decoded as an image: null unless it is a PNG of kTileSizePixels square, which is
    /// all the provider serves. The one check of whether a body is a tile.
    static QImage decodeTileImage(const QByteArray& body);

    /// The height in meters encoded in one pixel of the tiles (terrarium encoding)
    static constexpr double terrariumHeight(int r, int g, int b) { return (r * 256.0) + g + (b / 256.0) - 32768.0; }

    bool hasDataVersion() const final { return true; }
    double heightAt(QRgb pixel) const final { return terrariumHeight(qRed(pixel), qGreen(pixel), qBlue(pixel)); }
    int maxZoom() const final { return kMaxZoom; }
    int tileSizePixels() const final { return kTileSizePixels; }

    static constexpr const char* kProviderKey = "QGC Terrain";
    static constexpr const char* kProviderURL = "https://terrain.assets.qgroundcontrol.com";
    static constexpr const char* kTileJsonURL = "https://terrain.assets.qgroundcontrol.com/tilejson.json";
    static constexpr int kMaxZoom = 13;
    static constexpr int kTileSizePixels = 256;
    /// Mean tile size of an offline tile set over land: zoom 13 tiles averaged 45 KB at 60 places
    /// worldwide, and the lower zooms are larger. The mean of the whole pyramid is a quarter of
    /// that, most of its tiles being sea tiles of 757 bytes.
    static constexpr quint32 kAvgElevSize = 48000;

private:
    QString _getURL(int x, int y, int zoom) const final;
};

/// \brief Mapbox Terrain-RGB: worldwide elevation as PNG tiles, zooms 0-15 at 256 pixels, read with the Mapbox access
/// token of the application settings. height = -10000 + (R*65536 + G*256 + B) * 0.1 meters. Without a token there is
/// no URL, and every load fails.
class MapboxTerrainElevationProvider : public ElevationProvider
{
public:
    MapboxTerrainElevationProvider()
        : ElevationProvider(kProviderKey, QStringLiteral("https://www.mapbox.com/"), QStringLiteral("png"), kAvgElevSize,
                            MapProvider::TerrainMap)
    {}

    QByteArray serialize(const QByteArray& image) const final;

    /// The height in meters encoded in one pixel of the tiles (Terrain-RGB encoding)
    static constexpr double terrainRgbHeight(int r, int g, int b)
    {
        return -10000.0 + (((r * 65536.0) + (g * 256.0) + b) * 0.1);
    }

    double heightAt(QRgb pixel) const final { return terrainRgbHeight(qRed(pixel), qGreen(pixel), qBlue(pixel)); }
    int maxZoom() const final { return kMaxZoom; }

    static constexpr const char* kProviderKey = "Mapbox Terrain";
    static constexpr int kMaxZoom = 15;
    static constexpr quint32 kAvgElevSize = 60000;

private:
    QString _getURL(int x, int y, int zoom) const final;
};
