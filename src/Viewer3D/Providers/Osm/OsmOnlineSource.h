#pragma once

#include <utility>

#include <QtCore/QLoggingCategory>
#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtPositioning/QGeoCoordinate>

class QNetworkAccessManager;
class QNetworkReply;

Q_DECLARE_LOGGING_CATEGORY(OsmOnlineSourceLog)

/// OpenStreetMap buildings around a place, downloaded from the Overpass API into an .osm file that the OSM parser
/// reads. Areas sit on a fixed grid, so nearby places share one, and each is downloaded once and kept in the cache:
/// a place seen before also loads offline.
class OsmOnlineSource : public QObject
{
    Q_OBJECT

public:
    /// Half the width of a downloaded area
    static constexpr double kHalfSizeMeters = 750.0;
    /// Spacing of the grid areas are centred on, in degrees (about 550 m)
    static constexpr double kGridDegrees = 0.005;

    /// \a networkManager overrides the internally created one (test injection seam); it is not owned
    explicit OsmOnlineSource(QObject *parent = nullptr, QNetworkAccessManager *networkManager = nullptr);

    /// The centre of the area that holds \a place
    static QGeoCoordinate areaCenter(const QGeoCoordinate &place);
    /// The {southwest, northeast} corners of the area centred on \a center
    static std::pair<QGeoCoordinate, QGeoCoordinate> areaBounds(const QGeoCoordinate &center);
    /// Where the area centred on \a center is cached
    static QString cacheFilePath(const QGeoCoordinate &center);
    /// The Overpass query for the buildings within the given corners
    static QString overpassQuery(const QGeoCoordinate &southWest, const QGeoCoordinate &northEast);
    /// Overpass XML made a valid .osm file for the given corners, or empty when it is not OSM data
    static QByteArray osmFileData(const QByteArray &overpassReply, const QGeoCoordinate &southWest,
                                  const QGeoCoordinate &northEast);

    /// Loads the area that holds \a place: from the cache if it was downloaded before, else from Overpass.
    /// A load still running for another area is dropped.
    void load(const QGeoCoordinate &place);
    void cancel();

    bool loading() const { return !_reply.isNull(); }

signals:
    void loaded(const QString &filePath);
    void failed(const QString &reason);

private:
    void _replyFinished(QNetworkReply *reply, const QGeoCoordinate &center);

    QNetworkAccessManager *_networkManager = nullptr;
    QPointer<QNetworkReply> _reply;
    /// Counts loads and cancels: a cached area's queued delivery is dropped once another load or a cancel follows
    quint64 _generation = 0;
};
