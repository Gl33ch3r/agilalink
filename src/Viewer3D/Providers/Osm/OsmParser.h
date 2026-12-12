#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QString>
#include <QtGui/QVector2D>
#include <QtGui/QVector3D>
#include <QtQmlIntegration/QtQmlIntegration>

#include <functional>
#include <vector>

#include <QtCore/QList>

#include "Viewer3DMapProvider.h"

class OsmParserThread;
class QVariant;

class OsmParser : public Viewer3DMapProvider
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("")

    friend class OsmParserTest;

public:
    /// A building as drawn: its outline in local east/north meters and its height above the ground
    struct Footprint
    {
        std::vector<QVector2D> outline;
        QVector2D bbMin;
        QVector2D bbMax;
        float height = 0;
    };

    /// Distance between the points of a path checked against the buildings
    static constexpr float kConflictStepMeters = 2;

    explicit OsmParser(QObject *parent = nullptr);
    ~OsmParser() override;

    bool mapLoaded() const override { return _mapLoadedFlag; }
    QGeoCoordinate gpsRef() const override { return _gpsRefPoint; }
    std::pair<QGeoCoordinate, QGeoCoordinate> mapBoundingBox() const override { return {_coordinateMin, _coordinateMax}; }

    float buildingLevelHeight() const { return _buildingLevelHeight; }

    void setGpsRef(const QGeoCoordinate &gpsRef);
    void resetGpsRef();
    /// @param keepGpsRef keep the scene placed where it is, when it already is, and put the new buildings in it
    void parseOsmFile(const QString &filePath, bool keepGpsRef = false);
    QByteArray buildingToMesh();
    /// The buildings of the last buildingToMesh()
    const std::vector<Footprint> &footprints() const { return _footprints; }

    static bool insideOutline(const std::vector<QVector2D> &outline, const QVector2D &point);
    /// The segments of @a path, in local east/north/up meters, that pass through a building or less than
    /// @a clearance above its roof: their index, the segment from point i to point i + 1.
    /// @param groundAt the ground under a point, as the buildings stand on it
    static QList<int> pathConflicts(const std::vector<Footprint> &footprints, const std::vector<QVector3D> &path,
                                    float clearance, const std::function<float(const QVector2D &)> &groundAt);

signals:
    void buildingLevelHeightChanged();

private:
    void _setBuildingLevelHeight(const QVariant &value);
    void _onOsmParserFinished(bool isValid);
    void _triangulateWallsExtrudedPolygon(std::vector<QVector3D> &triangulatedMesh, const std::vector<QVector2D> &verticesCcw, float h, bool inverseOrder);
    void _triangulateRectangle(std::vector<QVector3D> &triangulatedMesh, const std::vector<QVector3D> &verticesCcw, bool invertNormal);

    OsmParserThread *_osmParserWorker = nullptr;
    std::vector<Footprint> _footprints;

    QGeoCoordinate _gpsRefPoint;
    QGeoCoordinate _coordinateMin;
    QGeoCoordinate _coordinateMax;

    float _buildingLevelHeight = 0;
    bool _gpsRefSet = false;
    bool _mapLoadedFlag = false;
};
