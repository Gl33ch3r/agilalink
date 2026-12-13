#pragma once

#include <QtCore/QHash>
#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QSet>
#include <QtPositioning/QGeoCoordinate>

#include "AISNmeaDecoder.h"
#include "AISVessel.h"
#include "MAVLinkMessageType.h"

class AISNmeaLink;
class QmlObjectListModel;
class QTimer;

/// The ships the vehicle's AIS receiver hears, with how close each passes to the active vehicle. They come as AIS_VESSEL
/// messages from the flight controller (ArduPilot), or as NMEA sentences from a receiver on the companion computer over
/// the network (see AISNmeaLink). A ship is an alert when it is within the Fly View settings' distance now, or will pass within it
/// inside their time; each new alert is spoken once.
class AISVesselManager : public QObject
{
    Q_OBJECT
    Q_MOC_INCLUDE("QmlObjectListModel.h")

    friend class AISVesselManagerTest;

    Q_PROPERTY(const QmlObjectListModel* vessels READ vessels CONSTANT)
    Q_PROPERTY(bool       enabled      READ enabled      NOTIFY enabledChanged)
    Q_PROPERTY(int        alertCount   READ alertCount   NOTIFY alertsChanged)
    /// The alert passing closest soonest, null when there is none
    Q_PROPERTY(AISVessel* closestAlert READ closestAlert NOTIFY alertsChanged)

public:
    explicit AISVesselManager(QObject* parent = nullptr);
    ~AISVesselManager() override;

    static AISVesselManager* instance();

    struct Approach
    {
        double distance = qQNaN();  ///< m at the closest approach
        double time = qQNaN();      ///< s until it, 0 when the two are already moving apart
    };

    static constexpr qint64 kExpiryMs = 6 * 60 * 1000;  ///< a ship not heard for this long is dropped
    static constexpr int kEvaluateMs = 1000;
    static constexpr int kMaxStaticPending = 500;

    /// The ship an AIS_VESSEL message describes; an invalid coordinate when it has no position
    static AISVessel::Info decode(const mavlink_message_t& message);
    /// The closest approach of two craft moving straight at constant speed (m/s) and course (degrees); a craft
    /// without a known course or speed is taken as still
    static Approach closestApproach(const QGeoCoordinate& own, double ownCourse, double ownSpeed,
                                    const QGeoCoordinate& other, double otherCourse, double otherSpeed);
    static bool isAlert(double range, const Approach& approach, double alertDistance, double alertTime);

    const QmlObjectListModel* vessels() const { return _vessels; }
    bool enabled() const;
    int alertCount() const { return _alertCount; }
    AISVessel* closestAlert() const { return _closestAlert; }

    void mavlinkMessageReceived(const mavlink_message_t& message);
    void vesselUpdate(const AISVessel::Info& info);
    /// An NMEA sentence from the companion computer's receiver
    void sentenceReceived(const QByteArray& sentence);

signals:
    void enabledChanged();
    void alertsChanged();

private:
    void _evaluate();
    void _clear();
    void _announce(const AISVessel* vessel);
    void _restartNetwork();

    QmlObjectListModel* _vessels = nullptr;
    QHash<uint32_t, AISVessel*> _byMmsi;
    QHash<uint32_t, AISVessel::Info> _staticPending;  ///< static data of ships not yet positioned
    QSet<uint32_t> _announced;  ///< alerts already spoken
    QTimer* _timer = nullptr;
    AISNmeaLink* _network = nullptr;
    AISNmeaDecoder _decoder;
    int _alertCount = 0;
    QPointer<AISVessel> _closestAlert;
};
