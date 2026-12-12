#include "CityMapGeometry.h"

#include "Fact.h"
#include "OsmOnlineSource.h"
#include "OsmParser.h"
#include "QGCLoggingCategory.h"
#include "SettingsManager.h"
#include "Viewer3DMapProvider.h"
#include "Viewer3DSettings.h"
#include "Viewer3DTerrainGeometry.h"

#include <QtCore/QTimer>

QGC_LOGGING_CATEGORY(CityMapGeometryLog, "Viewer3d.CityMapGeometry")

CityMapGeometry::CityMapGeometry()
    : _modelName(QStringLiteral("city_map_default_name"))
{
    Viewer3DSettings* viewer3DSettings = SettingsManager::instance()->viewer3DSettings();

    _online = viewer3DSettings->mapProvider()->rawValue().toUInt() == kProviderOnline;
    _setOsmFilePath(viewer3DSettings->osmFilePath()->rawValue());
    connect(viewer3DSettings->osmFilePath(), &Fact::rawValueChanged, this, &CityMapGeometry::_setOsmFilePath);
    connect(viewer3DSettings->mapProvider(), &Fact::rawValueChanged, this, &CityMapGeometry::_setProvider);
}

void CityMapGeometry::_setProvider(const QVariant &value)
{
    const bool online = value.toUInt() == kProviderOnline;
    if (online == _online) {
        return;
    }
    qCDebug(CityMapGeometryLog) << "Map data provider:" << (online ? "online" : "file");
    _online = online;
    emit onlineChanged();
    _clearViewer();
    _onlineAreaCenter = QGeoCoordinate();
    _onlineAreaFailed = false;
    _onlineAreaShown = false;
    if (_onlineSource) {
        _onlineSource->cancel();
    }
    if (_onlineRetryTimer) {
        _onlineRetryTimer->stop();
    }
    _loadOsmMap();
}

void CityMapGeometry::_onlineFailed()
{
    // The area is kept so moving inside it does not ask again at once; the retry, or leaving the area, does
    _onlineAreaFailed = true;
    if (!_onlineRetryTimer) {
        _onlineRetryTimer = new QTimer(this);
        _onlineRetryTimer->setSingleShot(true);
        _onlineRetryTimer->setInterval(kOnlineRetryMs);
        connect(_onlineRetryTimer, &QTimer::timeout, this, [this]() {
            if (_online && _onlineAreaFailed) {
                _loadOsmMap();
            }
        });
    }
    _onlineRetryTimer->start();
}

void CityMapGeometry::setCenter(const QGeoCoordinate &center)
{
    if (center == _center) {
        return;
    }
    _center = center;
    emit centerChanged();

    if (!_online || !_center.isValid()) {
        return;
    }
    // The buildings follow only once the place leaves the middle of the area already loaded
    if (_onlineAreaCenter.isValid()) {
        const auto [southWest, northEast] = OsmOnlineSource::areaBounds(_onlineAreaCenter);
        const double latMargin = (northEast.latitude() - southWest.latitude()) * kKeepAreaMargin;
        const double lonMargin = (northEast.longitude() - southWest.longitude()) * kKeepAreaMargin;
        if ((_center.latitude() > southWest.latitude() + latMargin) &&
            (_center.latitude() < northEast.latitude() - latMargin) &&
            (_center.longitude() > southWest.longitude() + lonMargin) &&
            (_center.longitude() < northEast.longitude() - lonMargin)) {
            return;
        }
    }
    _loadOsmMap();
}

void CityMapGeometry::_onlineLoaded(const QString &filePath)
{
    if (_online && _osmParser) {
        // Areas after the first go into the scene already placed, so the terrain is not fetched again
        _osmParser->parseOsmFile(filePath, _onlineAreaShown);
        _onlineAreaShown = true;
    }
}

void CityMapGeometry::setModelName(const QString &modelName)
{
    if (_modelName == modelName) {
        return;
    }
    _modelName = modelName;
    emit modelNameChanged();
}

void CityMapGeometry::_setOsmFilePath(const QVariant &value)
{
    _osmFilePath = value.toString();
    qCDebug(CityMapGeometryLog) << "OSM file path set to:" << _osmFilePath;
    emit osmFilePathChanged();
    if (!_online) {
        _clearViewer();
        _loadOsmMap();
    }
}

void CityMapGeometry::setMapProvider(Viewer3DMapProvider *newMapProvider)
{
    if (_mapProvider == newMapProvider) {
        return;
    }

    if (_osmParser) {
        disconnect(_osmParser, &OsmParser::buildingLevelHeightChanged, this, &CityMapGeometry::_updateViewer);
    }
    if (_mapProvider) {
        disconnect(_mapProvider, &Viewer3DMapProvider::mapChanged, this, &CityMapGeometry::_updateViewer);
    }

    _mapProvider = newMapProvider;
    _osmParser = qobject_cast<OsmParser*>(_mapProvider);

    if (_osmParser) {
        connect(_osmParser, &OsmParser::buildingLevelHeightChanged, this, &CityMapGeometry::_updateViewer);
    }
    if (_mapProvider) {
        connect(_mapProvider, &Viewer3DMapProvider::mapChanged, this, &CityMapGeometry::_updateViewer);
    }

    emit mapProviderChanged();
    _loadOsmMap();
}

bool CityMapGeometry::_loadOsmMap()
{
    if (!_osmParser) {
        return false;
    }

    if (!_online) {
        _osmParser->parseOsmFile(_osmFilePath);
        return true;
    }

    if (!_center.isValid()) {
        return false;
    }
    if (!_onlineSource) {
        _onlineSource = new OsmOnlineSource(this);
        connect(_onlineSource, &OsmOnlineSource::loaded, this, &CityMapGeometry::_onlineLoaded);
        connect(_onlineSource, &OsmOnlineSource::failed, this, &CityMapGeometry::_onlineFailed);
    }
    _onlineAreaCenter = OsmOnlineSource::areaCenter(_center);
    _onlineAreaFailed = false;
    if (_onlineRetryTimer) {
        _onlineRetryTimer->stop();
    }
    _onlineSource->load(_center);
    return true;
}

void CityMapGeometry::_updateViewer()
{
    clear();

    if (!_osmParser) {
        qCDebug(CityMapGeometryLog) << "updateViewer: no OSM parser set";
        return;
    }

    if (_osmParser->mapLoaded()) {
        _vertexData = _osmParser->buildingToMesh();
        qCDebug(CityMapGeometryLog) << "Building mesh generated:" << _vertexData.size() << "bytes";
        _showMesh();
    }
}

void CityMapGeometry::_showMesh()
{
    clear();
    if (!_vertexData.isEmpty()) {
        QByteArray vertexData = _vertexData;
        if (_terrain && _terrain->relief()) {
            float *p = reinterpret_cast<float *>(vertexData.data());
            const qsizetype vertexCount = vertexData.size() / static_cast<qsizetype>(3 * sizeof(float));
            for (qsizetype i = 0; i < vertexCount; ++i, p += 3) {
                p[2] += static_cast<float>(_terrain->reliefAtLocal(p[0], p[1]));
            }
        }

        constexpr int stride = 3 * sizeof(float);
        setVertexData(vertexData);
        setStride(stride);
        setPrimitiveType(QQuick3DGeometry::PrimitiveType::Triangles);
        addAttribute(QQuick3DGeometry::Attribute::PositionSemantic,
                     0,
                     QQuick3DGeometry::Attribute::F32Type);
    }
    update();
    _revision++;
    emit revisionChanged();
}

void CityMapGeometry::setTerrain(Viewer3DTerrainGeometry *terrain)
{
    if (_terrain == terrain) {
        return;
    }
    if (_terrain) {
        disconnect(_terrain, &Viewer3DTerrainGeometry::reliefChanged, this, &CityMapGeometry::_showMesh);
    }
    _terrain = terrain;
    if (_terrain) {
        connect(_terrain, &Viewer3DTerrainGeometry::reliefChanged, this, &CityMapGeometry::_showMesh);
    }
    emit terrainChanged();
    _showMesh();
}

QList<int> CityMapGeometry::pathConflicts(const QVariantList &path, double clearance) const
{
    if (!_osmParser || _vertexData.isEmpty()) {
        return {};
    }
    std::vector<QVector3D> points;
    points.reserve(path.size());
    for (const QVariant &point : path) {
        points.push_back(point.value<QVector3D>());
    }
    const Viewer3DTerrainGeometry *const terrain = _terrain;
    return OsmParser::pathConflicts(_osmParser->footprints(), points, static_cast<float>(clearance),
                                    [terrain](const QVector2D &ground) {
                                        return (terrain && terrain->relief())
                                                   ? static_cast<float>(terrain->reliefAtLocal(ground.x(), ground.y()))
                                                   : 0.0f;
                                    });
}

void CityMapGeometry::_clearViewer()
{
    clear();
    _vertexData.clear();
    update();
    _revision++;
    emit revisionChanged();
}
