#include "FlightLogBook.h"

#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QSettings>

#include "Fact.h"
#include "FactGroup.h"
#include "QGCLoggingCategory.h"
#include "QmlObjectListModel.h"
#include "Vehicle.h"

QGC_LOGGING_CATEGORY(FlightLogBookLog, "Vehicle.FlightLogBook")

namespace {

const QString kLogBookGroup = QStringLiteral("FlightLogBook");
const QString kLogBookKey = QStringLiteral("flights");

/// Every instance, so a flight recorded by one shows in the others
QList<FlightLogBook*>& logBooks()
{
    static QList<FlightLogBook*> list;
    return list;
}

QString vehicleKind(const Vehicle* vehicle)
{
    if (vehicle->boat()) {
        return QStringLiteral("boat");
    }
    if (vehicle->vtol()) {
        return QStringLiteral("vtol");
    }
    if (vehicle->fixedWing()) {
        return QStringLiteral("fixedWing");
    }
    if (vehicle->multiRotor()) {
        return QStringLiteral("multiRotor");
    }
    if (vehicle->rover()) {
        return QStringLiteral("rover");
    }
    return QString();
}

}  // namespace

FlightLogBook::FlightLogBook(QObject* parent)
    : QObject(parent)
{
    logBooks().append(this);
    _sampleTimer.setInterval(kTrackIntervalMs);
    (void) connect(&_sampleTimer, &QTimer::timeout, this, &FlightLogBook::_sample);
    _reload();
}

FlightLogBook::~FlightLogBook()
{
    logBooks().removeAll(this);
}

QList<QGeoCoordinate> FlightLogBook::thinned(const QList<QGeoCoordinate>& track, int maxPoints)
{
    if ((maxPoints < 2) || (track.count() <= maxPoints)) {
        return track;
    }
    QList<QGeoCoordinate> result;
    result.reserve(maxPoints);
    const double step = static_cast<double>(track.count() - 1) / (maxPoints - 1);
    for (int i = 0; i < maxPoints; i++) {
        result.append(track.at(qMin(track.count() - 1, qRound(i * step))));
    }
    return result;
}

double FlightLogBook::trackLength(const QList<QGeoCoordinate>& track)
{
    double length = 0;
    for (qsizetype i = 1; i < track.count(); i++) {
        length += track.at(i - 1).distanceTo(track.at(i));
    }
    return length;
}

QList<FlightLogBook::Flight> FlightLogBook::load()
{
    QSettings settings;
    settings.beginGroup(kLogBookGroup);
    const QJsonArray array = QJsonDocument::fromJson(settings.value(kLogBookKey).toByteArray()).array();

    QList<Flight> flights;
    for (const QJsonValue& value : array) {
        const QJsonObject object = value.toObject();
        Flight flight;
        flight.date = QDateTime::fromString(object.value(QStringLiteral("date")).toString(), Qt::ISODate);
        flight.title = object.value(QStringLiteral("title")).toString();
        flight.kind = object.value(QStringLiteral("kind")).toString();
        flight.seconds = object.value(QStringLiteral("seconds")).toDouble();
        flight.distance = object.value(QStringLiteral("distance")).toDouble();
        flight.maxAltitude = object.value(QStringLiteral("maxAltitude")).toDouble(qQNaN());
        flight.usedPercent = object.value(QStringLiteral("usedPercent")).toDouble(qQNaN());
        for (const QJsonValue& point : object.value(QStringLiteral("track")).toArray()) {
            const QJsonArray latLon = point.toArray();
            if (latLon.count() == 2) {
                flight.track.append(QGeoCoordinate(latLon.at(0).toDouble(), latLon.at(1).toDouble()));
            }
        }
        flights.append(flight);
    }
    return flights;
}

void FlightLogBook::save(const QList<Flight>& flights)
{
    QJsonArray array;
    for (const Flight& flight : flights.mid(qMax(qsizetype(0), flights.count() - kMaxFlights))) {
        QJsonArray track;
        for (const QGeoCoordinate& point : flight.track) {
            track.append(QJsonArray{point.latitude(), point.longitude()});
        }
        QJsonObject object{
            {QStringLiteral("date"), flight.date.toString(Qt::ISODate)},
            {QStringLiteral("title"), flight.title},
            {QStringLiteral("kind"), flight.kind},
            {QStringLiteral("seconds"), flight.seconds},
            {QStringLiteral("distance"), flight.distance},
            {QStringLiteral("track"), track},
        };
        // JSON has no NaN: an unknown value is left out
        if (!qIsNaN(flight.maxAltitude)) {
            object.insert(QStringLiteral("maxAltitude"), flight.maxAltitude);
        }
        if (!qIsNaN(flight.usedPercent)) {
            object.insert(QStringLiteral("usedPercent"), flight.usedPercent);
        }
        array.append(object);
    }

    QSettings settings;
    settings.beginGroup(kLogBookGroup);
    settings.setValue(kLogBookKey, QJsonDocument(array).toJson(QJsonDocument::Compact));

    for (FlightLogBook* const logBook : logBooks()) {
        logBook->_reload();
    }
}

void FlightLogBook::removeFlight(int index)
{
    // flights lists the newest first, the settings the oldest first
    QList<Flight> flights = load();
    const qsizetype stored = flights.count() - 1 - index;
    if ((index < 0) || (stored < 0)) {
        return;
    }
    flights.removeAt(stored);
    save(flights);
}

Vehicle* FlightLogBook::vehicle() const
{
    return _vehicle;
}

void FlightLogBook::setVehicle(Vehicle* vehicle)
{
    if (_vehicle == vehicle) {
        return;
    }
    if (_vehicle) {
        _vehicle->disconnect(this);
        _sampleTimer.stop();
        _recording = false;
    }
    _vehicle = vehicle;
    emit vehicleChanged();

    if (_vehicle) {
        (void) connect(_vehicle, &Vehicle::armedChanged, this, &FlightLogBook::_armedChanged);
        if (_vehicle->armed()) {
            _armedChanged(true);
        }
    }
}

double FlightLogBook::_batteryPercent() const
{
    if (!_vehicle || (_vehicle->batteries()->count() == 0)) {
        return qQNaN();
    }
    Fact* const fact = _vehicle->batteries()->value<FactGroup*>(0)->getFact(QStringLiteral("percentRemaining"));
    return fact ? fact->rawValue().toDouble() : qQNaN();
}

double FlightLogBook::_altitude() const
{
    if (!_vehicle) {
        return qQNaN();
    }
    return _vehicle->altitudeRelative()->rawValue().toDouble();
}

void FlightLogBook::_armedChanged(bool armed)
{
    if (!_vehicle) {
        return;
    }
    if (armed) {
        _current = Flight();
        _current.date = QDateTime::currentDateTime();
        _current.title = _vehicle->vehicleTypeString();
        _current.kind = vehicleKind(_vehicle);
        _current.usedPercent = _batteryPercent();
        _recording = true;
        _sample();
        _sampleTimer.start();
        return;
    }
    if (_recording) {
        _finish();
    }
}

void FlightLogBook::_sample()
{
    if (!_vehicle || !_recording) {
        return;
    }
    const QGeoCoordinate position = _vehicle->coordinate();
    if (position.isValid()) {
        const QGeoCoordinate point(position.latitude(), position.longitude());
        if (_current.track.isEmpty() || (_current.track.last().distanceTo(point) > 0.5)) {
            _current.track.append(point);
        }
    }
    const double altitude = _altitude();
    if (!qIsNaN(altitude) && (qIsNaN(_current.maxAltitude) || (altitude > _current.maxAltitude))) {
        _current.maxAltitude = altitude;
    }
}

void FlightLogBook::_finish()
{
    _sample();
    _sampleTimer.stop();
    _recording = false;

    _current.seconds = _current.date.secsTo(QDateTime::currentDateTime());
    if (_current.seconds < kMinFlightSeconds) {
        qCDebug(FlightLogBookLog) << "Armed too briefly to log:" << _current.seconds << "s";
        return;
    }
    _current.distance = trackLength(_current.track);
    _current.track = thinned(_current.track, kMaxTrackPoints);
    _current.usedPercent = _current.usedPercent - _batteryPercent();
    qCDebug(FlightLogBookLog) << "Logged a flight of" << _current.seconds << "s and" << _current.distance << "m";

    QList<Flight> flights = load();
    flights.append(_current);
    save(flights);
}

void FlightLogBook::_reload()
{
    _flights = load();
    _flightsVariant.clear();
    _monthSeconds = 0;
    _monthDistance = 0;

    const QDate today = QDate::currentDate();
    for (qsizetype i = _flights.count() - 1; i >= 0; i--) {
        const Flight& flight = _flights.at(i);
        QVariantList track;
        for (const QGeoCoordinate& point : flight.track) {
            track.append(QVariant::fromValue(QVariantList{point.latitude(), point.longitude()}));
        }
        _flightsVariant.append(QVariantMap{
            {QStringLiteral("date"), flight.date},
            {QStringLiteral("title"), flight.title},
            {QStringLiteral("kind"), flight.kind},
            {QStringLiteral("seconds"), flight.seconds},
            {QStringLiteral("distance"), flight.distance},
            {QStringLiteral("maxAltitude"), flight.maxAltitude},
            {QStringLiteral("usedPercent"), flight.usedPercent},
            {QStringLiteral("track"), track},
        });
        const QDate date = flight.date.date();
        if ((date.year() == today.year()) && (date.month() == today.month())) {
            _monthSeconds += flight.seconds;
            _monthDistance += flight.distance;
        }
    }
    emit flightsChanged();
}
