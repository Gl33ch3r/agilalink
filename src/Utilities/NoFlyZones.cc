#include "NoFlyZones.h"

#include <algorithm>

#include <QtCore/QCoreApplication>
#include <QtCore/QDateTime>
#include <QtCore/QDir>
#include <QtCore/QFile>
#include <QtCore/QFileInfo>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QSaveFile>
#include <QtCore/QStandardPaths>
#include <QtCore/QTimer>
#include <QtCore/QUrlQuery>
#include <QtCore/QtMath>
#include <QtNetwork/QNetworkAccessManager>
#include <QtNetwork/QNetworkReply>
#include <QtNetwork/QNetworkRequest>

#include "AppMessages.h"
#include "Fact.h"
#include "PlanViewSettings.h"
#include "QGCLoggingCategory.h"
#include "SettingsManager.h"

QGC_LOGGING_CATEGORY(NoFlyZonesLog, "Utilities.NoFlyZones")

namespace {

const QUrl kOverpassUrl(QStringLiteral("https://overpass-api.de/api/interpreter"));
constexpr int kTimeoutMs = 60000;
constexpr double kEarthRadiusMeters = 6371000.0;

bool isClosed(const QJsonObject& tags)
{
    return (tags.value(QStringLiteral("disused")).toString() == QStringLiteral("yes"))
           || (tags.value(QStringLiteral("abandoned")).toString() == QStringLiteral("yes"));
}

}  // namespace

NoFlyZones::NoFlyZones(QObject* parent, QNetworkAccessManager* networkManager)
    : QObject(parent)
    , _networkManager(networkManager ? networkManager : new QNetworkAccessManager(this))
    , _retryTimer(new QTimer(this))
{
    _retryTimer->setSingleShot(true);
    _retryTimer->setInterval(kRetryMs);
    (void) connect(_retryTimer, &QTimer::timeout, this, &NoFlyZones::_update);

    PlanViewSettings* const settings = SettingsManager::instance()->planViewSettings();
    (void) connect(settings->noFlyZones(), &Fact::rawValueChanged, this, [this]() {
        emit enabledChanged();
        if (!enabled()) {
            _cancel();
            _retryTimer->stop();
        }
        _update();
    });
    (void) connect(settings->airportDistance(), &Fact::rawValueChanged, this, [this]() {
        emit radiusChanged();
        _updateZones();
    });
}

NoFlyZones::~NoFlyZones()
{
    _cancel();
}

QPoint NoFlyZones::cellOf(const QGeoCoordinate& coordinate)
{
    return QPoint(qFloor(coordinate.longitude()), qFloor(coordinate.latitude()));
}

QString NoFlyZones::overpassQuery(const QPoint& cell)
{
    const double south = cell.y() - kCellMarginDegrees;
    const double west = cell.x() - kCellMarginDegrees;
    const double north = cell.y() + 1 + kCellMarginDegrees;
    const double east = cell.x() + 1 + kCellMarginDegrees;
    return QStringLiteral("[out:json][timeout:60];nwr[\"aeroway\"=\"aerodrome\"](%1,%2,%3,%4);out center tags;")
        .arg(south).arg(west).arg(north).arg(east);
}

std::optional<QList<NoFlyZones::Airport>> NoFlyZones::parseReply(const QByteArray& reply)
{
    const QJsonDocument json = QJsonDocument::fromJson(reply);
    const QJsonValue elements = json.object().value(QStringLiteral("elements"));
    if (!json.isObject() || !elements.isArray()) {
        return std::nullopt;
    }

    QList<Airport> airports;
    for (const QJsonValue& value : elements.toArray()) {
        const QJsonObject element = value.toObject();
        const QJsonObject tags = element.value(QStringLiteral("tags")).toObject();
        if (isClosed(tags)) {
            continue;
        }
        // Areas carry their middle as the center Overpass adds to them
        const QJsonObject position = element.contains(QStringLiteral("center"))
                                         ? element.value(QStringLiteral("center")).toObject()
                                         : element;
        const QGeoCoordinate coordinate(position.value(QStringLiteral("lat")).toDouble(qQNaN()),
                                        position.value(QStringLiteral("lon")).toDouble(qQNaN()));
        if (!coordinate.isValid()) {
            continue;
        }

        Airport airport;
        airport.coordinate = coordinate;
        airport.code = tags.value(QStringLiteral("icao")).toString();
        if (airport.code.isEmpty()) {
            airport.code = tags.value(QStringLiteral("iata")).toString();
        }
        airport.name = tags.value(QStringLiteral("name:en")).toString();
        if (airport.name.isEmpty()) {
            airport.name = tags.value(QStringLiteral("name")).toString();
        }
        if (airport.name.isEmpty()) {
            airport.name = airport.code.isEmpty() ? QCoreApplication::translate("NoFlyZones", "Airfield") : airport.code;
        }
        airports.append(airport);
    }
    return airports;
}

double NoFlyZones::distanceToSegment(const QGeoCoordinate& point, const QGeoCoordinate& a, const QGeoCoordinate& b)
{
    // Flat projection around the point: exact enough for the few kilometers of a zone
    const double metersPerDegree = kEarthRadiusMeters * M_PI / 180.0;
    const double lonScale = qCos(qDegreesToRadians(point.latitude()));
    const auto project = [&](const QGeoCoordinate& coordinate) {
        double longitudeDelta = coordinate.longitude() - point.longitude();
        if (longitudeDelta > 180.0) {
            longitudeDelta -= 360.0;
        } else if (longitudeDelta < -180.0) {
            longitudeDelta += 360.0;
        }
        return QPointF(longitudeDelta * lonScale * metersPerDegree,
                       (coordinate.latitude() - point.latitude()) * metersPerDegree);
    };

    const QPointF start = project(a);
    const QPointF end = project(b);
    const QPointF direction = end - start;
    const double lengthSquared = QPointF::dotProduct(direction, direction);
    double t = 0;
    if (lengthSquared > 0) {
        t = std::clamp(-QPointF::dotProduct(start, direction) / lengthSquared, 0.0, 1.0);
    }
    const QPointF closest = start + (direction * t);
    return qSqrt(QPointF::dotProduct(closest, closest));
}

QList<NoFlyZones::Conflict> NoFlyZones::findConflicts(const QList<QGeoCoordinate>& path,
                                                      const QList<Airport>& airports, double radius)
{
    QList<Conflict> conflicts;
    if (path.isEmpty()) {
        return conflicts;
    }

    for (int i = 0; i < airports.count(); i++) {
        Conflict closest;
        closest.distance = qInf();
        if (path.count() == 1) {
            closest.distance = distanceToSegment(airports[i].coordinate, path[0], path[0]);
        }
        for (int leg = 0; leg + 1 < path.count(); leg++) {
            const double distance = distanceToSegment(airports[i].coordinate, path[leg], path[leg + 1]);
            if (distance < closest.distance) {
                closest.distance = distance;
                closest.leg = leg;
            }
        }
        if (closest.distance < radius) {
            closest.airport = i;
            conflicts.append(closest);
        }
    }

    std::sort(conflicts.begin(), conflicts.end(),
              [](const Conflict& first, const Conflict& second) { return first.distance < second.distance; });
    return conflicts;
}

void NoFlyZones::setCoordinate(const QGeoCoordinate& coordinate)
{
    if (_coordinate == coordinate) {
        return;
    }
    _coordinate = coordinate;
    emit coordinateChanged();
    _update();
}

void NoFlyZones::setPath(const QVariantList& path)
{
    if (_path == path) {
        return;
    }
    _path = path;
    emit pathChanged();
    _update();
}

bool NoFlyZones::enabled() const
{
    return SettingsManager::instance()->planViewSettings()->noFlyZones()->rawValue().toBool();
}

double NoFlyZones::radius() const
{
    return SettingsManager::instance()->planViewSettings()->airportDistance()->rawValue().toDouble();
}

QList<QPoint> NoFlyZones::_neededCells() const
{
    QList<QPoint> cells;
    const auto add = [&cells](const QGeoCoordinate& coordinate) {
        if (!coordinate.isValid()) {
            return;
        }
        const QPoint cell = cellOf(coordinate);
        if (!cells.contains(cell) && (cells.count() < kMaxCells)) {
            cells.append(cell);
        }
    };
    add(_coordinate);
    for (const QVariant& point : _path) {
        add(point.value<QGeoCoordinate>());
    }
    return cells;
}

QString NoFlyZones::_cacheFile(const QPoint& cell) const
{
    return QStringLiteral("%1/NoFlyZones/airports_%2_%3.json")
        .arg(QStandardPaths::writableLocation(QStandardPaths::CacheLocation))
        .arg(cell.y())
        .arg(cell.x());
}

void NoFlyZones::_update()
{
    if (!enabled()) {
        _updateZones();
        return;
    }

    // Cells are read from the cache first: the zones show at once, also without a connection
    for (const QPoint& cell : _neededCells()) {
        if (_cells.contains(cell)) {
            continue;
        }
        QFile file(_cacheFile(cell));
        if (!file.open(QIODevice::ReadOnly)) {
            continue;
        }
        const std::optional<QList<Airport>> airports = parseReply(file.readAll());
        if (!airports) {
            continue;
        }
        _cells.insert(cell, *airports);
        const QDateTime saved = QFileInfo(file).lastModified();
        if (saved.daysTo(QDateTime::currentDateTime()) > kCacheMaxAgeDays) {
            _staleCells.append(cell);
        }
        qCDebug(NoFlyZonesLog) << "Airports of cell" << cell << "from the cache";
    }

    _updateZones();
    if (!_retryTimer->isActive()) {
        _fetchNext();
    }
}

void NoFlyZones::_fetchNext()
{
    // Unit tests stay off the network, and a request in flight would outlive their fixtures
    if (_reply || !enabled() || QGC::runningUnitTests()) {
        return;
    }

    for (const QPoint& cell : _neededCells()) {
        if (_cells.contains(cell) && !_staleCells.contains(cell)) {
            continue;
        }

        QUrlQuery form;
        form.addQueryItem(QStringLiteral("data"), overpassQuery(cell));

        QNetworkRequest request(kOverpassUrl);
        request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/x-www-form-urlencoded"));
        request.setHeader(QNetworkRequest::UserAgentHeader,
                          QStringLiteral("%1/%2").arg(QCoreApplication::applicationName(),
                                                      QCoreApplication::applicationVersion()));
        request.setTransferTimeout(kTimeoutMs);

        qCDebug(NoFlyZonesLog) << "Downloading the airports of cell" << cell;
        QNetworkReply* const reply = _networkManager->post(request, form.toString(QUrl::FullyEncoded).toUtf8());
        _reply = reply;
        (void) connect(reply, &QNetworkReply::finished, this, [this, reply, cell]() { _replyFinished(reply, cell); });
        emit loadingChanged();
        return;
    }
}

void NoFlyZones::_replyFinished(QNetworkReply* reply, const QPoint& cell)
{
    reply->deleteLater();
    if (_reply != reply) {
        return;
    }
    _reply.clear();
    emit loadingChanged();

    const QByteArray data = (reply->error() == QNetworkReply::NoError) ? reply->readAll() : QByteArray();
    const std::optional<QList<Airport>> airports = parseReply(data);
    if (!airports) {
        _setErrorString(reply->error() == QNetworkReply::NoError ? tr("The map service sent no airports")
                                                                 : reply->errorString());
        qCWarning(NoFlyZonesLog) << "No airports for cell" << cell << ":" << _errorString;
        _retryTimer->start();
        return;
    }

    _setErrorString(QString());
    _cells.insert(cell, *airports);
    _staleCells.removeAll(cell);
    qCDebug(NoFlyZonesLog) << airports->count() << "airports in cell" << cell;

    const QString filePath = _cacheFile(cell);
    (void) QDir().mkpath(QFileInfo(filePath).absolutePath());
    QSaveFile file(filePath);
    if (file.open(QIODevice::WriteOnly)) {
        (void) file.write(data);
        if (!file.commit()) {
            qCWarning(NoFlyZonesLog) << "Could not save" << filePath;
        }
    }

    _updateZones();
    _fetchNext();
}

void NoFlyZones::_cancel()
{
    if (!_reply) {
        return;
    }
    QNetworkReply* const reply = _reply;
    _reply.clear();
    reply->disconnect(this);
    reply->abort();
    reply->deleteLater();
    emit loadingChanged();
}

void NoFlyZones::_updateZones()
{
    _airports.clear();
    if (enabled()) {
        // Neighbouring cells overlap by their margins, so an airport near an edge comes from both
        for (const QPoint& cell : _neededCells()) {
            for (const Airport& airport : _cells.value(cell)) {
                const bool known = std::any_of(_airports.cbegin(), _airports.cend(), [&airport](const Airport& other) {
                    return (other.name == airport.name) && (other.coordinate.distanceTo(airport.coordinate) < 1.0);
                });
                if (!known) {
                    _airports.append(airport);
                }
            }
        }
    }

    QVariantList zones;
    for (const Airport& airport : std::as_const(_airports)) {
        zones.append(QVariantMap{
            {QStringLiteral("name"), airport.name},
            {QStringLiteral("code"), airport.code},
            {QStringLiteral("coordinate"), QVariant::fromValue(airport.coordinate)},
            {QStringLiteral("radius"), radius()},
        });
    }
    if (zones != _zones) {
        _zones = zones;
        emit zonesChanged();
    }
    _updateConflicts();
}

void NoFlyZones::_updateConflicts()
{
    QList<QGeoCoordinate> path;
    for (const QVariant& point : std::as_const(_path)) {
        const QGeoCoordinate coordinate = point.value<QGeoCoordinate>();
        if (coordinate.isValid()) {
            path.append(coordinate);
        }
    }

    QVariantList conflicts;
    for (const Conflict& conflict : findConflicts(path, _airports, radius())) {
        const Airport& airport = _airports[conflict.airport];
        conflicts.append(QVariantMap{
            {QStringLiteral("name"), airport.name},
            {QStringLiteral("code"), airport.code},
            {QStringLiteral("coordinate"), QVariant::fromValue(airport.coordinate)},
            {QStringLiteral("distance"), conflict.distance},
            {QStringLiteral("leg"), conflict.leg},
        });
    }
    if (conflicts != _conflicts) {
        _conflicts = conflicts;
        emit conflictsChanged();
    }
}

void NoFlyZones::_setErrorString(const QString& errorString)
{
    if (_errorString == errorString) {
        return;
    }
    _errorString = errorString;
    emit errorStringChanged();
}
