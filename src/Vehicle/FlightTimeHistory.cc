#include "FlightTimeHistory.h"

#include <numeric>

#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QSettings>
#include <QtCore/QtMath>

#include "Fact.h"
#include "FactGroup.h"
#include "MissionEndurance.h"
#include "QGCLoggingCategory.h"
#include "QmlObjectListModel.h"
#include "Vehicle.h"

QGC_LOGGING_CATEGORY(FlightTimeHistoryLog, "Vehicle.FlightTimeHistory")

namespace {

const QString kSettingsGroup = QStringLiteral("FlightTimeHistory");

/// Every instance, so a flight recorded by one shows in the others
QList<FlightTimeHistory*>& instances()
{
    static QList<FlightTimeHistory*> list;
    return list;
}

QString settingsKey(const QString& vehicleKind)
{
    return vehicleKind.isEmpty() ? QStringLiteral("other") : vehicleKind;
}

double mean(const QList<double>& values)
{
    return values.isEmpty() ? qQNaN() : std::accumulate(values.cbegin(), values.cend(), 0.0) / values.count();
}

}  // namespace

FlightTimeHistory::FlightTimeHistory(QObject* parent)
    : QObject(parent)
{
    instances().append(this);
    _reload();
}

FlightTimeHistory::~FlightTimeHistory()
{
    instances().removeAll(this);
}

double FlightTimeHistory::endurance(const Flight& flight)
{
    if ((flight.seconds < kMinFlightSeconds) || (flight.usedPercent < kMinUsedPercent)) {
        return qQNaN();
    }
    return flight.seconds * 100.0 / flight.usedPercent;
}

FlightTimeHistory::Summary FlightTimeHistory::summarize(const QList<Flight>& flights)
{
    QList<double> endurances;
    for (const Flight& flight : flights) {
        const double value = endurance(flight);
        if (!qIsNaN(value)) {
            endurances.append(value);
        }
    }

    Summary summary;
    summary.count = static_cast<int>(endurances.count());
    if (endurances.isEmpty()) {
        return summary;
    }
    summary.learnedEndurance = mean(endurances.mid(qMax(0, summary.count - kRecentFlights)));
    if (summary.count >= kTrendFlights) {
        const double first = mean(endurances.first(kRecentFlights));
        summary.trendPercent = ((summary.learnedEndurance / first) - 1.0) * 100.0;
    }
    return summary;
}

QList<FlightTimeHistory::Flight> FlightTimeHistory::load(const QString& vehicleKind)
{
    QSettings settings;
    settings.beginGroup(kSettingsGroup);
    const QJsonArray array = QJsonDocument::fromJson(settings.value(settingsKey(vehicleKind)).toByteArray()).array();

    QList<Flight> flights;
    for (const QJsonValue& value : array) {
        const QJsonObject object = value.toObject();
        Flight flight;
        flight.date = QDateTime::fromString(object.value(QStringLiteral("date")).toString(), Qt::ISODate);
        flight.seconds = object.value(QStringLiteral("seconds")).toDouble();
        flight.usedPercent = object.value(QStringLiteral("usedPercent")).toDouble();
        flights.append(flight);
    }
    return flights;
}

void FlightTimeHistory::save(const QString& vehicleKind, const QList<Flight>& flights)
{
    QJsonArray array;
    for (const Flight& flight : flights.mid(qMax(qsizetype(0), flights.count() - kMaxFlights))) {
        array.append(QJsonObject{
            {QStringLiteral("date"), flight.date.toString(Qt::ISODate)},
            {QStringLiteral("seconds"), flight.seconds},
            {QStringLiteral("usedPercent"), flight.usedPercent},
        });
    }

    QSettings settings;
    settings.beginGroup(kSettingsGroup);
    settings.setValue(settingsKey(vehicleKind), QJsonDocument(array).toJson(QJsonDocument::Compact));

    for (FlightTimeHistory* const history : instances()) {
        if (history->_vehicleKind == vehicleKind) {
            history->_reload();
        }
    }
}

void FlightTimeHistory::applyToSettings()
{
    if (qIsNaN(_summary.learnedEndurance)) {
        return;
    }
    MissionEndurance::enduranceFact(_vehicleKind)->setRawValue(qRound(_summary.learnedEndurance / 60.0));
}

Vehicle* FlightTimeHistory::vehicle() const
{
    return _vehicle;
}

void FlightTimeHistory::setVehicle(Vehicle* vehicle)
{
    if (_vehicle == vehicle) {
        return;
    }
    if (_vehicle) {
        _vehicle->disconnect(this);
    }
    _vehicle = vehicle;
    _armedAt = QDateTime();
    emit vehicleChanged();

    if (_vehicle) {
        (void) connect(_vehicle, &Vehicle::armedChanged, this, &FlightTimeHistory::_armedChanged);
        if (_vehicle->armed()) {
            _armedChanged(true);
        }
    }
}

void FlightTimeHistory::setVehicleKind(const QString& vehicleKind)
{
    if (_vehicleKind == vehicleKind) {
        return;
    }
    _vehicleKind = vehicleKind;
    emit vehicleKindChanged();
    _reload();
}

double FlightTimeHistory::_batteryPercent() const
{
    if (!_vehicle || (_vehicle->batteries()->count() == 0)) {
        return qQNaN();
    }
    Fact* const fact = _vehicle->batteries()->value<FactGroup*>(0)->getFact(QStringLiteral("percentRemaining"));
    return fact ? fact->rawValue().toDouble() : qQNaN();
}

void FlightTimeHistory::_armedChanged(bool armed)
{
    if (armed) {
        _armedAt = QDateTime::currentDateTime();
        _armedPercent = _batteryPercent();
        return;
    }
    if (!_armedAt.isValid()) {
        return;
    }

    Flight flight;
    flight.date = _armedAt;
    flight.seconds = _armedAt.secsTo(QDateTime::currentDateTime());
    flight.usedPercent = _armedPercent - _batteryPercent();
    _armedAt = QDateTime();

    if (qIsNaN(endurance(flight))) {
        qCDebug(FlightTimeHistoryLog) << "Flight too short to learn from:" << flight.seconds << "s"
                                      << flight.usedPercent << "%";
        return;
    }
    qCDebug(FlightTimeHistoryLog) << "Flight of" << flight.seconds << "s used" << flight.usedPercent << "% for"
                                  << _vehicleKind;
    QList<Flight> flights = load(_vehicleKind);
    flights.append(flight);
    save(_vehicleKind, flights);
}

void FlightTimeHistory::_reload()
{
    _summary = summarize(load(_vehicleKind));
    emit historyChanged();
}
