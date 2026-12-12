#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QList>
#include <QtCore/QPointer>
#include <QtCore/QVariantList>
#include <QtCore/QString>
#include <QtPositioning/QGeoCoordinate>
#include <QtQmlIntegration/QtQmlIntegration>
#include <QtQuick3D/QQuick3DGeometry>

#include "Viewer3DTerrainGeometry.h"

class OsmOnlineSource;
class QTimer;
class OsmParser;
class QVariant;
class Viewer3DMapProvider;

class CityMapGeometry : public QQuick3DGeometry
{
    Q_OBJECT
    QML_ELEMENT
    Q_MOC_INCLUDE("Viewer3DMapProvider.h")

    friend class CityMapGeometryTest;

    Q_PROPERTY(QString              modelName   READ modelName   WRITE setModelName   NOTIFY modelNameChanged)
    Q_PROPERTY(Viewer3DMapProvider *mapProvider  READ mapProvider WRITE setMapProvider NOTIFY mapProviderChanged)
    /// Where the buildings are wanted, for the online provider: the vehicle, else the scene's place
    Q_PROPERTY(QGeoCoordinate       center       READ center      WRITE setCenter      NOTIFY centerChanged)
    Q_PROPERTY(bool                 online       READ online                           NOTIFY onlineChanged)
    /// The ground the buildings stand on, for its relief
    Q_PROPERTY(Viewer3DTerrainGeometry *terrain  READ terrain     WRITE setTerrain     NOTIFY terrainChanged)
    /// Changes whenever the buildings do
    Q_PROPERTY(int                  revision     READ revision                         NOTIFY revisionChanged)

public:
    CityMapGeometry();

    QString modelName() const { return _modelName; }
    void setModelName(const QString &modelName);

    QString osmFilePath() const { return _osmFilePath; }

    Viewer3DMapProvider *mapProvider() const { return _mapProvider; }
    void setMapProvider(Viewer3DMapProvider *newMapProvider);

    QGeoCoordinate center() const { return _center; }
    void setCenter(const QGeoCoordinate &center);

    bool online() const { return _online; }

    Viewer3DTerrainGeometry *terrain() const { return _terrain; }
    void setTerrain(Viewer3DTerrainGeometry *terrain);

    int revision() const { return _revision; }

    /// The segments of @a path, a list of points in local east/north/up meters above the ground at the scene's
    /// reference, that pass through a building or less than @a clearance meters above one. See OsmParser::pathConflicts.
    Q_INVOKABLE QList<int> pathConflicts(const QVariantList &path, double clearance) const;

signals:
    void modelNameChanged();
    void osmFilePathChanged();
    void mapProviderChanged();
    void centerChanged();
    void onlineChanged();
    void terrainChanged();
    void revisionChanged();

private:
    static constexpr uint kProviderOnline = 1;  ///< Viewer3DSettings::mapProvider value
    /// Share of the loaded area on each side that the place may enter before the next area is loaded
    static constexpr double kKeepAreaMargin = 0.2;
    /// How long after a failed download it is tried again
    static constexpr int kOnlineRetryMs = 30000;

    void _setOsmFilePath(const QVariant &value);
    void _setProvider(const QVariant &value);
    void _onlineLoaded(const QString &filePath);
    void _onlineFailed();
    void _updateViewer();
    void _clearViewer();
    /// Shows the buildings of _vertexData, stood on the relief of the terrain
    void _showMesh();
    bool _loadOsmMap();

    Viewer3DMapProvider *_mapProvider = nullptr;
    OsmParser *_osmParser = nullptr;

    QString _modelName;
    QString _osmFilePath;

    bool _online = false;
    OsmOnlineSource *_onlineSource = nullptr;
    QGeoCoordinate _center;
    QGeoCoordinate _onlineAreaCenter;  ///< the area loaded, loading or failed, invalid for none
    bool _onlineAreaFailed = false;
    bool _onlineAreaShown = false;     ///< an online area has been placed in the scene    ///< the area failed to load; the retry timer asks again
    QTimer *_onlineRetryTimer = nullptr;
    QByteArray _vertexData;
    QPointer<Viewer3DTerrainGeometry> _terrain;
    int _revision = 0;
};
