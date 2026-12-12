#pragma once

#include <QtGui/QVector2D>
#include <QtGui/QVector3D>
#include <QtPositioning/QGeoCoordinate>
#include <QtQmlIntegration/QtQmlIntegration>
#include <QtQuick3D/QQuick3DGeometry>

#include <vector>

#include "TerrainRequest.h"

class Viewer3DTerrainGeometry : public QQuick3DGeometry
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(int            sectorCount   READ sectorCount   WRITE setSectorCount   NOTIFY sectorCountChanged)
    Q_PROPERTY(int            stackCount    READ stackCount    WRITE setStackCount    NOTIFY stackCountChanged)
    Q_PROPERTY(QGeoCoordinate roiMin        READ roiMin        WRITE setRoiMin        NOTIFY roiMinChanged)
    Q_PROPERTY(QGeoCoordinate roiMax        READ roiMax        WRITE setRoiMax        NOTIFY roiMaxChanged)
    Q_PROPERTY(QGeoCoordinate refCoordinate READ refCoordinate WRITE setRefCoordinate NOTIFY refCoordinateChanged)
    /// Whether the ground has its terrain heights, see Viewer3DSettings::terrainRelief
    Q_PROPERTY(bool           relief        READ relief                               NOTIFY reliefChanged)

    friend class Viewer3DTerrainGeometryTest;

public:
    explicit Viewer3DTerrainGeometry();

    /// Distance between the terrain heights the ground is shaped by
    static constexpr double kReliefSpacingMeters = 25;
    static constexpr int kMaxReliefCells = 128;

    /// Cells along a side @a spanMeters long: one per kReliefSpacingMeters, at least @a minimumCells
    static int reliefCells(double spanMeters, int minimumCells);

    Q_INVOKABLE void updateEarthData();

    /// The ground at @a coordinate above the ground at refCoordinate, in meters: 0 without relief or outside the ground
    Q_INVOKABLE double reliefAt(const QGeoCoordinate &coordinate) const;
    /// reliefAt() for a point in the local east/north meters of refCoordinate
    double reliefAtLocal(float east, float north) const;
    bool relief() const { return !_heights.empty(); }

    int sectorCount() const { return _sectorCount; }
    void setSectorCount(int newSectorCount);

    int stackCount() const { return _stackCount; }
    void setStackCount(int newStackCount);

    QGeoCoordinate roiMin() const { return _roiMin; }
    void setRoiMin(const QGeoCoordinate &newRoiMin);

    QGeoCoordinate roiMax() const { return _roiMax; }
    void setRoiMax(const QGeoCoordinate &newRoiMax);

    QGeoCoordinate refCoordinate() const { return _refCoordinate; }
    void setRefCoordinate(const QGeoCoordinate &newRefCoordinate);

signals:
    void sectorCountChanged();
    void stackCountChanged();
    void roiMinChanged();
    void roiMaxChanged();
    void refCoordinateChanged();
    void reliefChanged();

private:
    /// @param columns and @param rows of the grid, 0 for the sector and stack counts
    bool _buildTerrain(const QGeoCoordinate &roiMinCoordinate, const QGeoCoordinate &roiMaxCoordinate, const QGeoCoordinate &refCoordinate, bool scale,
                       int columns = 0, int rows = 0);
    void _requestHeights();
    void _dropHeights();
    static QVector3D _computeFaceNormal(const QVector3D &x1, const QVector3D &x2, const QVector3D &x3);
    void _clearScene();

    std::vector<QVector3D> _vertices;
    std::vector<QVector2D> _texCoords;
    std::vector<QVector3D> _normals;

    QGeoCoordinate _roiMin;
    QGeoCoordinate _roiMax;
    QGeoCoordinate _refCoordinate;

    int _sectorCount = 0;
    int _stackCount = 0;

    /// Heights above the ground at refCoordinate of the vertices of the relief grid, north row first, west first
    std::vector<float> _heights;
    TerrainRequest _heightsRequest;
    int _gridColumns = 0;
    int _gridRows = 0;
    QGeoCoordinate _gridMin;
    QGeoCoordinate _gridMax;
    QGeoCoordinate _gridRef;
};
