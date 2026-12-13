#pragma once

#include <QtCore/QElapsedTimer>
#include <QtCore/QObject>
#include <QtCore/QString>
#include <QtCore/QtNumeric>
#include <QtPositioning/QGeoCoordinate>

/// A ship heard over AIS, as the vehicle's AIS receiver reports it in AIS_VESSEL messages. What is not reported is NaN
/// or empty. AISVesselManager works out how close it passes to the active vehicle.
class AISVessel : public QObject
{
    Q_OBJECT

    friend class AISVesselManagerTest;

    Q_PROPERTY(uint           mmsi          READ mmsi          CONSTANT)
    Q_PROPERTY(QString        name          READ name          NOTIFY infoChanged)
    Q_PROPERTY(QString        callsign      READ callsign      NOTIFY infoChanged)
    /// The name, else the callsign, else the MMSI
    Q_PROPERTY(QString        label         READ label         NOTIFY infoChanged)
    Q_PROPERTY(QGeoCoordinate coordinate    READ coordinate    NOTIFY infoChanged)
    Q_PROPERTY(double         course        READ course        NOTIFY infoChanged)  ///< degrees over ground
    Q_PROPERTY(double         heading       READ heading       NOTIFY infoChanged)  ///< degrees, true
    Q_PROPERTY(double         speed         READ speed         NOTIFY infoChanged)  ///< m/s over ground
    Q_PROPERTY(QString        typeText      READ typeText      NOTIFY infoChanged)
    Q_PROPERTY(QString        statusText    READ statusText    NOTIFY infoChanged)
    Q_PROPERTY(double         length        READ length        NOTIFY infoChanged)  ///< m
    Q_PROPERTY(double         beam          READ beam          NOTIFY infoChanged)  ///< m
    Q_PROPERTY(double         range         READ range         NOTIFY approachChanged)  ///< m from the active vehicle
    Q_PROPERTY(double         cpaDistance   READ cpaDistance   NOTIFY approachChanged)  ///< m at the closest approach
    Q_PROPERTY(double         cpaTime       READ cpaTime       NOTIFY approachChanged)  ///< s until the closest approach
    Q_PROPERTY(bool           alert         READ alert         NOTIFY approachChanged)
    Q_PROPERTY(int            secondsSinceUpdate READ secondsSinceUpdate NOTIFY approachChanged)

public:
    struct Info
    {
        uint32_t mmsi = 0;
        QString name;
        QString callsign;
        QGeoCoordinate coordinate;
        double course = qQNaN();
        double heading = qQNaN();
        double speed = qQNaN();
        int type = 0;           ///< AIS_TYPE
        int navStatus = 15;     ///< AIS_NAV_STATUS, 15 when not reported
        double length = qQNaN();
        double beam = qQNaN();
    };

    explicit AISVessel(const Info& info, QObject* parent = nullptr);

    /// The kind of ship an AIS_TYPE stands for
    static QString typeTextFor(int type);
    /// What an AIS_NAV_STATUS says the ship is doing, empty when not reported
    static QString statusTextFor(int navStatus);

    void update(const Info& info);
    /// Takes the name, callsign, type and size of a static data report, keeping the position and motion
    void updateStatic(const Info& info);
    void setApproach(double range, double cpaDistance, double cpaTime, bool alert);

    uint mmsi() const { return _info.mmsi; }
    QString name() const { return _info.name; }
    QString callsign() const { return _info.callsign; }
    QString label() const;
    QGeoCoordinate coordinate() const { return _info.coordinate; }
    double course() const { return _info.course; }
    double heading() const { return _info.heading; }
    double speed() const { return _info.speed; }
    int type() const { return _info.type; }
    QString typeText() const { return typeTextFor(_info.type); }
    QString statusText() const { return statusTextFor(_info.navStatus); }
    double length() const { return _info.length; }
    double beam() const { return _info.beam; }
    double range() const { return _range; }
    double cpaDistance() const { return _cpaDistance; }
    double cpaTime() const { return _cpaTime; }
    bool alert() const { return _alert; }
    qint64 msecsSinceUpdate() const { return _lastUpdate.elapsed(); }
    int secondsSinceUpdate() const { return static_cast<int>(_lastUpdate.elapsed() / 1000); }

signals:
    void infoChanged();
    void approachChanged();

private:
    Info _info;
    QElapsedTimer _lastUpdate;
    double _range = qQNaN();
    double _cpaDistance = qQNaN();
    double _cpaTime = qQNaN();
    bool _alert = false;
};
