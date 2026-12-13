#include "AISVesselManager.h"

#include <QtCore/QApplicationStatic>
#include <QtCore/QTimer>
#include <QtCore/QtMath>

#include "AISNmeaLink.h"
#include "AudioOutput.h"
#include "Fact.h"
#include "FactGroup.h"
#include "FlyViewSettings.h"
#include "MAVLinkLib.h"
#include "MultiVehicleManager.h"
#include "QGCLoggingCategory.h"
#include "QmlObjectListModel.h"
#include "SettingsManager.h"
#include "Vehicle.h"
#include "VehicleGPSFactGroup.h"

QGC_LOGGING_CATEGORY(AISVesselManagerLog, "AIS.AISVesselManager")

Q_APPLICATION_STATIC(AISVesselManager, _aisVesselManager);

namespace {

constexpr double kEarthRadiusMeters = 6371000.0;

/// An AIS text field: 6-bit ASCII padded with '@' or spaces, maybe without a terminating NUL
QString aisText(const char* text, qsizetype size)
{
    QString value = QString::fromLatin1(text, qstrnlen(text, static_cast<size_t>(size)));
    while (value.endsWith(QLatin1Char('@')) || value.endsWith(QLatin1Char(' '))) {
        value.chop(1);
    }
    return value.trimmed();
}

double factValue(FactGroup* group, const QString& name)
{
    Fact* const fact = group ? group->getFact(name) : nullptr;
    return fact ? fact->rawValue().toDouble() : qQNaN();
}

}  // namespace

AISVesselManager::AISVesselManager(QObject* parent)
    : QObject(parent)
    , _vessels(new QmlObjectListModel(this))
    , _timer(new QTimer(this))
    , _network(new AISNmeaLink(this))
{
    _timer->setInterval(kEvaluateMs);
    (void) connect(_timer, &QTimer::timeout, this, &AISVesselManager::_evaluate);
    _timer->start();

    FlyViewSettings* const settings = SettingsManager::instance()->flyViewSettings();
    (void) connect(settings->aisVessels(), &Fact::rawValueChanged, this, [this]() {
        emit enabledChanged();
        if (!enabled()) {
            _clear();
        }
        _restartNetwork();
    });

    (void) connect(_network, &AISNmeaLink::sentenceReceived, this, &AISVesselManager::sentenceReceived);
    (void) connect(_network, &AISNmeaLink::errorOccurred, this, [](const QString& error) {
        qCWarning(AISVesselManagerLog) << error;
    });
    for (Fact* const fact : {settings->aisNetworkSource(), settings->aisNetworkHost(), settings->aisNetworkPort()}) {
        (void) connect(fact, &Fact::rawValueChanged, this, &AISVesselManager::_restartNetwork);
    }
    _restartNetwork();
}

AISVesselManager::~AISVesselManager() = default;

AISVesselManager* AISVesselManager::instance()
{
    return _aisVesselManager();
}

AISVessel::Info AISVesselManager::decode(const mavlink_message_t& message)
{
    mavlink_ais_vessel_t ais{};
    mavlink_msg_ais_vessel_decode(&message, &ais);

    AISVessel::Info info;
    info.mmsi = ais.MMSI;
    if ((ais.lat != INT32_MAX) && (ais.lon != INT32_MAX)) {
        info.coordinate = QGeoCoordinate(ais.lat / 1e7, ais.lon / 1e7);
    }
    if ((ais.flags & AIS_FLAGS_VALID_COG) && (ais.COG < 36000)) {
        info.course = ais.COG / 100.0;
    }
    if (ais.heading < 36000) {
        info.heading = ais.heading / 100.0;
    }
    if ((ais.flags & AIS_FLAGS_VALID_VELOCITY) && (ais.velocity != UINT16_MAX)) {
        info.speed = ais.velocity / 100.0;
    }
    if ((ais.flags & AIS_FLAGS_VALID_DIMENSIONS) && (ais.dimension_bow != UINT16_MAX) && (ais.dimension_stern != UINT16_MAX)) {
        info.length = ais.dimension_bow + ais.dimension_stern;
        if ((ais.dimension_port != UINT8_MAX) && (ais.dimension_starboard != UINT8_MAX)) {
            info.beam = ais.dimension_port + ais.dimension_starboard;
        }
    }
    if (ais.flags & AIS_FLAGS_VALID_NAME) {
        info.name = aisText(ais.name, sizeof(ais.name));
    }
    if (ais.flags & AIS_FLAGS_VALID_CALLSIGN) {
        info.callsign = aisText(ais.callsign, sizeof(ais.callsign));
    }
    info.type = ais.type;
    info.navStatus = ais.navigational_status;
    return info;
}

AISVesselManager::Approach AISVesselManager::closestApproach(const QGeoCoordinate& own, double ownCourse,
                                                             double ownSpeed, const QGeoCoordinate& other,
                                                             double otherCourse, double otherSpeed)
{
    Approach approach;
    if (!own.isValid() || !other.isValid()) {
        return approach;
    }

    // Flat projection around the own craft: exact enough for the few kilometers an approach matters over
    const double metersPerDegree = kEarthRadiusMeters * M_PI / 180.0;
    const double east = (other.longitude() - own.longitude()) * qCos(qDegreesToRadians(own.latitude())) * metersPerDegree;
    const double north = (other.latitude() - own.latitude()) * metersPerDegree;

    const auto velocity = [](double course, double speed) {
        if (qIsNaN(course) || qIsNaN(speed)) {
            return QPointF(0, 0);
        }
        const double radians = qDegreesToRadians(course);
        return QPointF(speed * qSin(radians), speed * qCos(radians));
    };
    const QPointF relativePosition(east, north);
    const QPointF relativeVelocity = velocity(otherCourse, otherSpeed) - velocity(ownCourse, ownSpeed);

    const double speedSquared = QPointF::dotProduct(relativeVelocity, relativeVelocity);
    double time = 0;
    if (speedSquared > 1e-6) {
        time = qMax(0.0, -QPointF::dotProduct(relativePosition, relativeVelocity) / speedSquared);
    }
    const QPointF closest = relativePosition + (relativeVelocity * time);
    approach.distance = qSqrt(QPointF::dotProduct(closest, closest));
    approach.time = time;
    return approach;
}

bool AISVesselManager::isAlert(double range, const Approach& approach, double alertDistance, double alertTime)
{
    if (range < alertDistance) {
        return true;
    }
    return (approach.distance < alertDistance) && (approach.time <= alertTime);
}

bool AISVesselManager::enabled() const
{
    return SettingsManager::instance()->flyViewSettings()->aisVessels()->rawValue().toBool();
}

void AISVesselManager::mavlinkMessageReceived(const mavlink_message_t& message)
{
    if ((message.msgid != MAVLINK_MSG_ID_AIS_VESSEL) || !enabled()) {
        return;
    }
    vesselUpdate(decode(message));
}

void AISVesselManager::vesselUpdate(const AISVessel::Info& info)
{
    AISVessel* const known = _byMmsi.value(info.mmsi);
    if (known) {
        if (info.coordinate.isValid()) {
            known->update(info);
        } else {
            known->updateStatic(info);
        }
        return;
    }
    // Static data without a position waits for the ship's first position report
    if (!info.coordinate.isValid()) {
        if (_staticPending.size() < kMaxStaticPending) {
            _staticPending.insert(info.mmsi, info);
        }
        return;
    }

    AISVessel* const vessel = new AISVessel(info, this);
    if (_staticPending.contains(info.mmsi)) {
        vessel->updateStatic(_staticPending.take(info.mmsi));
    }
    _byMmsi.insert(info.mmsi, vessel);
    _vessels->append(vessel);
    qCDebug(AISVesselManagerLog) << "New vessel" << info.mmsi << info.name;
}

void AISVesselManager::sentenceReceived(const QByteArray& sentence)
{
    if (!enabled()) {
        return;
    }
    const std::optional<AISVessel::Info> info = _decoder.decodeSentence(sentence);
    if (info) {
        vesselUpdate(*info);
    }
}

void AISVesselManager::_restartNetwork()
{
    FlyViewSettings* const settings = SettingsManager::instance()->flyViewSettings();
    const auto source = static_cast<AISNmeaLink::Source>(settings->aisNetworkSource()->rawValue().toUInt());
    if (!enabled() || (source == AISNmeaLink::SourceOff)) {
        _network->stop();
        return;
    }
    _network->start(source, settings->aisNetworkHost()->rawValue().toString().trimmed(),
                    static_cast<quint16>(settings->aisNetworkPort()->rawValue().toUInt()));
}

void AISVesselManager::_evaluate()
{
    // Ships no longer heard
    for (int i = _vessels->count() - 1; i >= 0; i--) {
        AISVessel* const vessel = _vessels->value<AISVessel*>(i);
        if (vessel->msecsSinceUpdate() > kExpiryMs) {
            qCDebug(AISVesselManagerLog) << "Vessel lost" << vessel->mmsi();
            _byMmsi.remove(vessel->mmsi());
            _announced.remove(vessel->mmsi());
            (void) _vessels->removeAt(i);
            vessel->deleteLater();
        }
    }

    Vehicle* const vehicle = MultiVehicleManager::instance()->activeVehicle();
    const QGeoCoordinate own = vehicle ? vehicle->coordinate() : QGeoCoordinate();
    double ownCourse = qQNaN();
    double ownSpeed = qQNaN();
    if (vehicle) {
        ownCourse = factValue(vehicle->gpsFactGroup(), QStringLiteral("courseOverGround"));
        if (qIsNaN(ownCourse)) {
            ownCourse = vehicle->getFact(QStringLiteral("heading"))->rawValue().toDouble();
        }
        ownSpeed = vehicle->getFact(QStringLiteral("groundSpeed"))->rawValue().toDouble();
    }

    FlyViewSettings* const settings = SettingsManager::instance()->flyViewSettings();
    const double alertDistance = settings->aisAlertDistance()->rawValue().toDouble();
    const double alertTime = settings->aisAlertTime()->rawValue().toDouble() * 60.0;

    int alertCount = 0;
    AISVessel* closest = nullptr;
    for (int i = 0; i < _vessels->count(); i++) {
        AISVessel* const vessel = _vessels->value<AISVessel*>(i);
        if (!own.isValid()) {
            vessel->setApproach(qQNaN(), qQNaN(), qQNaN(), false);
            continue;
        }
        const double range = own.distanceTo(vessel->coordinate());
        const Approach approach = closestApproach(own, ownCourse, ownSpeed, vessel->coordinate(), vessel->course(),
                                                  vessel->speed());
        const bool alert = isAlert(range, approach, alertDistance, alertTime);
        vessel->setApproach(range, approach.distance, approach.time, alert);

        if (alert) {
            alertCount++;
            if (!closest || (approach.time < closest->cpaTime())
                || ((approach.time == closest->cpaTime()) && (approach.distance < closest->cpaDistance()))) {
                closest = vessel;
            }
            if (!_announced.contains(vessel->mmsi())) {
                _announced.insert(vessel->mmsi());
                _announce(vessel);
            }
        } else {
            _announced.remove(vessel->mmsi());
        }
    }

    if ((alertCount != _alertCount) || (closest != _closestAlert)) {
        _alertCount = alertCount;
        _closestAlert = closest;
        emit alertsChanged();
    }
}

void AISVesselManager::_clear()
{
    _byMmsi.clear();
    _staticPending.clear();
    _announced.clear();
    _vessels->clearAndDeleteContents();
    _alertCount = 0;
    _closestAlert.clear();
    emit alertsChanged();
}

void AISVesselManager::_announce(const AISVessel* vessel)
{
    const int meters = qRound(vessel->cpaDistance());
    QString text;
    if (vessel->cpaTime() < 30) {
        text = tr("Vessel %1 within %2 meters").arg(vessel->label()).arg(qRound(vessel->range()));
    } else {
        text = tr("Vessel %1 passes within %2 meters in %3 minutes")
                   .arg(vessel->label())
                   .arg(meters)
                   .arg(qMax(1, qRound(vessel->cpaTime() / 60.0)));
    }
    qCDebug(AISVesselManagerLog) << text;
    AudioOutput::instance()->say(text.toLower());
}
