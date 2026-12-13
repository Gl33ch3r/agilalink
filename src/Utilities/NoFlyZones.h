#pragma once

#include <optional>

#include <QtCore/QByteArray>
#include <QtCore/QHash>
#include <QtCore/QList>
#include <QtCore/QObject>
#include <QtCore/QPoint>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtCore/QVariantList>
#include <QtPositioning/QGeoCoordinate>
#include <QtQmlIntegration/QtQmlIntegration>

class QNetworkAccessManager;
class QNetworkReply;
class QTimer;

/// The airports around a place, or for boats its seaports (ports and harbours), from OpenStreetMap, each with a zone of
/// the distance the Plan View settings keep from them, and the parts of a route that enter those zones. They are fetched
/// per 1° cell and kept in the cache for kCacheMaxAgeDays, so the zones still show without a connection.
class NoFlyZones : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    friend class NoFlyZonesTest;

    /// Airports, or seaports for a boat
    Q_PROPERTY(Kind           kind         READ kind        WRITE setKind       NOTIFY kindChanged)
    /// Where the zones are wanted
    Q_PROPERTY(QGeoCoordinate coordinate   READ coordinate  WRITE setCoordinate NOTIFY coordinateChanged)
    /// The route checked against the zones: QGeoCoordinates flown in order. Its cells are fetched as well.
    Q_PROPERTY(QVariantList   path         READ path        WRITE setPath       NOTIFY pathChanged)
    Q_PROPERTY(bool           enabled      READ enabled                         NOTIFY enabledChanged)
    Q_PROPERTY(bool           loading      READ loading                         NOTIFY loadingChanged)
    Q_PROPERTY(double         radius       READ radius                          NOTIFY radiusChanged)  ///< meters
    /// The zones of the cells fetched: maps of name, code, coordinate and radius
    Q_PROPERTY(QVariantList   zones        READ zones                           NOTIFY zonesChanged)
    /// The zones the path enters, closest first: maps of name, code, coordinate, distance (closest approach in meters)
    /// and leg (index of the path point the closest leg starts from)
    Q_PROPERTY(QVariantList   conflicts    READ conflicts                       NOTIFY conflictsChanged)
    Q_PROPERTY(QString        errorString  READ errorString                     NOTIFY errorStringChanged)

public:
    /// @param networkManager in place of one of its own: for unit tests
    explicit NoFlyZones(QObject* parent = nullptr, QNetworkAccessManager* networkManager = nullptr);
    ~NoFlyZones() override;

    enum Kind {
        Airports,
        Seaports,
    };
    Q_ENUM(Kind)

    struct Airport
    {
        QString name;
        QString code;  ///< ICAO code, else IATA code, else empty
        QGeoCoordinate coordinate;
    };

    struct Conflict
    {
        int airport = -1;  ///< index into the airports checked
        int leg = 0;
        double distance = 0;
    };

    static constexpr double kCellMarginDegrees = 0.25;  ///< reaches past the largest zone, see the airportDistance setting
    static constexpr int kMaxCells = 9;
    static constexpr int kCacheMaxAgeDays = 30;
    static constexpr int kRetryMs = 60 * 1000;

    /// The 1° cell a coordinate is in: x the longitude and y the latitude of its south west corner
    static QPoint cellOf(const QGeoCoordinate& coordinate);
    /// The Overpass query for the airports of a cell and its margin
    static QString overpassQuery(const QPoint& cell, Kind kind = Airports);
    /// The airports of an Overpass JSON reply, nothing if it is not one
    static std::optional<QList<Airport>> parseReply(const QByteArray& reply, Kind kind = Airports);
    /// The distance in meters from point to the segment between a and b
    static double distanceToSegment(const QGeoCoordinate& point, const QGeoCoordinate& a, const QGeoCoordinate& b);
    /// The airports a path comes closer to than radius meters, closest first
    static QList<Conflict> findConflicts(const QList<QGeoCoordinate>& path, const QList<Airport>& airports,
                                         double radius);

    Kind kind() const { return _kind; }
    void setKind(Kind kind);

    QGeoCoordinate coordinate() const { return _coordinate; }
    void setCoordinate(const QGeoCoordinate& coordinate);

    QVariantList path() const { return _path; }
    void setPath(const QVariantList& path);

    bool enabled() const;
    bool loading() const { return _reply != nullptr; }
    double radius() const;
    QVariantList zones() const { return _zones; }
    QVariantList conflicts() const { return _conflicts; }
    QString errorString() const { return _errorString; }

signals:
    void kindChanged();
    void coordinateChanged();
    void pathChanged();
    void enabledChanged();
    void loadingChanged();
    void radiusChanged();
    void zonesChanged();
    void conflictsChanged();
    void errorStringChanged();

private:
    QList<QPoint> _neededCells() const;
    QString _cacheFile(const QPoint& cell) const;
    void _update();
    void _fetchNext();
    void _replyFinished(QNetworkReply* reply, const QPoint& cell);
    void _cancel();
    void _updateZones();
    void _updateConflicts();
    void _setErrorString(const QString& errorString);

    QNetworkAccessManager* _networkManager = nullptr;
    QPointer<QNetworkReply> _reply;
    QTimer* _retryTimer = nullptr;
    Kind _kind = Airports;
    QGeoCoordinate _coordinate;
    QVariantList _path;
    QHash<QPoint, QList<Airport>> _cells;  ///< airports per cell loaded
    QList<QPoint> _staleCells;             ///< loaded from an old cache file, fetched again
    QList<Airport> _airports;              ///< of the cells needed
    QVariantList _zones;
    QVariantList _conflicts;
    QString _errorString;
};
