#include "ElevationMapProvider.h"

#include <QtCore/QDir>
#include <QtCore/QTemporaryFile>
#include <QtGui/QImage>

#include "AppSettings.h"
#include "SettingsManager.h"

QImage ElevationProvider::decodeTile(const QByteArray& body) const
{
    QImage tile;
    if (!tile.loadFromData(body, "PNG") || (tile.width() != tileSizePixels()) || (tile.height() != tileSizePixels())) {
        return QImage();
    }
    return tile;
}

QByteArray QGCTerrainElevationProvider::serialize(const QByteArray& image) const
{
    return decodeTileImage(image).isNull() ? QByteArray() : image;
}

QImage QGCTerrainElevationProvider::decodeTileImage(const QByteArray& body)
{
    QImage tile;
    if (!tile.loadFromData(body, "PNG") || (tile.width() != kTileSizePixels) || (tile.height() != kTileSizePixels)) {
        return QImage();
    }
    return tile;
}

QString QGCTerrainElevationProvider::_getURL(int x, int y, int zoom) const
{
    return QStringLiteral("%1/terrarium/%2/%3/%4.png").arg(kProviderURL).arg(zoom).arg(x).arg(y);
}

QByteArray MapboxTerrainElevationProvider::serialize(const QByteArray& image) const
{
    return decodeTile(image).isNull() ? QByteArray() : image;
}

QString MapboxTerrainElevationProvider::_getURL(int x, int y, int zoom) const
{
    const QString token = SettingsManager::instance()->appSettings()->mapboxToken()->rawValue().toString();
    if (token.isEmpty()) {
        return QString();
    }
    return QStringLiteral("https://api.mapbox.com/v4/mapbox.terrain-rgb/%1/%2/%3.pngraw?access_token=%4")
        .arg(zoom)
        .arg(x)
        .arg(y)
        .arg(token);
}
