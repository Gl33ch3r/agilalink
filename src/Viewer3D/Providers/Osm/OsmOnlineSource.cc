#include "OsmOnlineSource.h"

#include <cmath>

#include <QtCore/QCoreApplication>
#include <QtCore/QDir>
#include <QtCore/QFileInfo>
#include <QtCore/QSaveFile>
#include <QtCore/QStandardPaths>
#include <QtCore/QTimer>
#include <QtCore/QUrlQuery>
#include <QtNetwork/QNetworkAccessManager>
#include <QtNetwork/QNetworkReply>
#include <QtNetwork/QNetworkRequest>

#include "QGCLoggingCategory.h"

QGC_LOGGING_CATEGORY(OsmOnlineSourceLog, "Viewer3d.OsmOnlineSource")

namespace {

const QUrl kOverpassUrl(QStringLiteral("https://overpass-api.de/api/interpreter"));
constexpr int kTimeoutMs = 90000;

QString coordinateText(double degrees)
{
    return QString::number(degrees, 'f', 6);
}

}  // namespace

OsmOnlineSource::OsmOnlineSource(QObject *parent, QNetworkAccessManager *networkManager)
    : QObject(parent)
    , _networkManager(networkManager ? networkManager : new QNetworkAccessManager(this))
{
}

QGeoCoordinate OsmOnlineSource::areaCenter(const QGeoCoordinate &place)
{
    return QGeoCoordinate(std::round(place.latitude() / kGridDegrees) * kGridDegrees,
                          std::round(place.longitude() / kGridDegrees) * kGridDegrees, 0);
}

std::pair<QGeoCoordinate, QGeoCoordinate> OsmOnlineSource::areaBounds(const QGeoCoordinate &center)
{
    const QGeoCoordinate south = center.atDistanceAndAzimuth(kHalfSizeMeters, 180);
    const QGeoCoordinate west = center.atDistanceAndAzimuth(kHalfSizeMeters, 270);
    const QGeoCoordinate north = center.atDistanceAndAzimuth(kHalfSizeMeters, 0);
    const QGeoCoordinate east = center.atDistanceAndAzimuth(kHalfSizeMeters, 90);
    return {QGeoCoordinate(south.latitude(), west.longitude(), 0), QGeoCoordinate(north.latitude(), east.longitude(), 0)};
}

QString OsmOnlineSource::cacheFilePath(const QGeoCoordinate &center)
{
    const QString directory = QStandardPaths::writableLocation(QStandardPaths::CacheLocation) + QStringLiteral("/Viewer3D");
    return directory + QStringLiteral("/buildings_%1_%2.osm")
                           .arg(QString::number(center.latitude(), 'f', 3), QString::number(center.longitude(), 'f', 3));
}

QString OsmOnlineSource::overpassQuery(const QGeoCoordinate &southWest, const QGeoCoordinate &northEast)
{
    const QString bbox = QStringLiteral("%1,%2,%3,%4")
                             .arg(coordinateText(southWest.latitude()), coordinateText(southWest.longitude()),
                                  coordinateText(northEast.latitude()), coordinateText(northEast.longitude()));
    return QStringLiteral("[out:xml][timeout:60][bbox:%1];"
                          "(way[\"building\"];way[\"building:part\"];relation[\"building\"];);"
                          "(._;>;);out body qt;")
        .arg(bbox);
}

QByteArray OsmOnlineSource::osmFileData(const QByteArray &overpassReply, const QGeoCoordinate &southWest,
                                        const QGeoCoordinate &northEast)
{
    const qsizetype osmStart = overpassReply.indexOf("<osm");
    if (osmStart < 0) {
        return QByteArray();
    }
    // Overpass reports a query it could not finish within OSM data, as a remark
    if (overpassReply.contains("<remark>") && overpassReply.contains("runtime error")) {
        return QByteArray();
    }
    const qsizetype osmTagEnd = overpassReply.indexOf('>', osmStart);
    if (osmTagEnd < 0) {
        return QByteArray();
    }
    if (overpassReply.contains("<bounds")) {
        return overpassReply;
    }

    // The scene covers the whole area asked for, also where it has few buildings or none
    const QByteArray bounds = QStringLiteral("\n  <bounds minlat=\"%1\" minlon=\"%2\" maxlat=\"%3\" maxlon=\"%4\"/>")
                                  .arg(coordinateText(southWest.latitude()), coordinateText(southWest.longitude()),
                                       coordinateText(northEast.latitude()), coordinateText(northEast.longitude()))
                                  .toUtf8();
    QByteArray data = overpassReply;
    data.insert(osmTagEnd + 1, bounds);
    return data;
}

void OsmOnlineSource::load(const QGeoCoordinate &place)
{
    cancel();
    if (!place.isValid()) {
        return;
    }

    const QGeoCoordinate center = areaCenter(place);
    const QString filePath = cacheFilePath(center);
    if (QFile::exists(filePath)) {
        qCDebug(OsmOnlineSourceLog) << "Buildings around" << center << "from the cache";
        const quint64 generation = _generation;
        QTimer::singleShot(0, this, [this, filePath, generation]() {
            if (generation == _generation) {
                emit loaded(filePath);
            }
        });
        return;
    }

    const auto [southWest, northEast] = areaBounds(center);
    QUrlQuery form;
    form.addQueryItem(QStringLiteral("data"), overpassQuery(southWest, northEast));

    QNetworkRequest request(kOverpassUrl);
    request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/x-www-form-urlencoded"));
    request.setHeader(QNetworkRequest::UserAgentHeader,
                      QStringLiteral("%1/%2").arg(QCoreApplication::applicationName(),
                                                  QCoreApplication::applicationVersion()));
    request.setTransferTimeout(kTimeoutMs);

    qCDebug(OsmOnlineSourceLog) << "Downloading buildings around" << center;
    QNetworkReply *const reply = _networkManager->post(request, form.toString(QUrl::FullyEncoded).toUtf8());
    _reply = reply;
    (void) connect(reply, &QNetworkReply::finished, this, [this, reply, center]() { _replyFinished(reply, center); });
}

void OsmOnlineSource::cancel()
{
    _generation++;
    if (_reply) {
        QNetworkReply *const reply = _reply;
        _reply.clear();
        reply->disconnect(this);
        reply->abort();
        reply->deleteLater();
    }
}

void OsmOnlineSource::_replyFinished(QNetworkReply *reply, const QGeoCoordinate &center)
{
    reply->deleteLater();
    if (_reply != reply) {
        return;
    }
    _reply.clear();

    if (reply->error() != QNetworkReply::NoError) {
        qCWarning(OsmOnlineSourceLog) << "Overpass download failed:" << reply->errorString();
        emit failed(reply->errorString());
        return;
    }

    const auto [southWest, northEast] = areaBounds(center);
    const QByteArray data = osmFileData(reply->readAll(), southWest, northEast);
    if (data.isEmpty()) {
        qCWarning(OsmOnlineSourceLog) << "Overpass sent no OSM data for" << center;
        emit failed(tr("The building service sent no map data"));
        return;
    }

    const QString filePath = cacheFilePath(center);
    (void) QDir().mkpath(QFileInfo(filePath).absolutePath());
    QSaveFile file(filePath);
    if (!file.open(QIODevice::WriteOnly) || (file.write(data) != data.size()) || !file.commit()) {
        qCWarning(OsmOnlineSourceLog) << "Could not save" << filePath << file.errorString();
        emit failed(file.errorString());
        return;
    }
    qCDebug(OsmOnlineSourceLog) << "Buildings around" << center << "saved," << data.size() << "bytes";
    emit loaded(filePath);
}
