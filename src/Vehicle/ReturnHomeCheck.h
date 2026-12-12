#pragma once

#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtQmlIntegration/QtQmlIntegration>

class QTimer;
class Vehicle;

/// In flight, whether the battery still takes the vehicle home: the time to fly home in the wind and come down, against
/// the flight time left before the low-battery reserve. Says so once each time the margin gets tight.
class ReturnHomeCheck : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    friend class ReturnHomeCheckTest;

    Q_PROPERTY(Vehicle* vehicle       READ vehicle        WRITE setVehicle        NOTIFY vehicleChanged)
    /// multiRotor, fixedWing, vtol, rover, boat or anything else, for the flight time setting used without telemetry
    Q_PROPERTY(QString  vehicleKind   READ vehicleKind    WRITE setVehicleKind    NOTIFY vehicleKindChanged)
    /// The wind used when the vehicle reports none: m/s and degrees it blows from, NaN when unknown
    Q_PROPERTY(double   windSpeed     READ windSpeed      WRITE setWindSpeed      NOTIFY windChanged)
    Q_PROPERTY(double   windDirection READ windDirection  WRITE setWindDirection  NOTIFY windChanged)
    Q_PROPERTY(bool     active        READ active                                 NOTIFY updated)  ///< flying with all it needs
    Q_PROPERTY(double   timeToHome    READ timeToHome                             NOTIFY updated)  ///< s
    Q_PROPERTY(double   timeLeft      READ timeLeft                               NOTIFY updated)  ///< s before the reserve
    Q_PROPERTY(Level    level         READ level                                  NOTIFY updated)

public:
    explicit ReturnHomeCheck(QObject* parent = nullptr);

    enum Level {
        LevelOk,
        LevelSoon,  ///< little to spare: turn for home soon
        LevelNow,   ///< the battery only just takes the vehicle home
    };
    Q_ENUM(Level)

    static constexpr double kNowSpareSeconds = 30;
    static constexpr double kSoonSpareSeconds = 120;
    static constexpr double kSoonSpareFraction = 0.5;  ///< of the time home, when that is more than kSoonSpareSeconds
    static constexpr int kUpdateMs = 1000;

    /// Seconds to fly distance meters home on course at airspeed in the wind, then come down from altitude at
    /// descentSpeed (0 for a vehicle that descends on the way). Infinite when the wind stops it.
    static double timeToHome(double distance, double course, double airspeed, double windSpeed,
                             double windFromDirection, double altitude, double descentSpeed);
    /// Seconds left before the reserve: from the battery's own estimate of the time to empty when it has one, else
    /// from the flight time on a full battery
    static double timeLeft(double batteryPercent, double batteryTimeRemaining, double enduranceTime,
                           double reservePercent);
    static Level levelFor(double timeToHome, double timeLeft);

    Vehicle* vehicle() const;
    void setVehicle(Vehicle* vehicle);

    QString vehicleKind() const { return _vehicleKind; }
    void setVehicleKind(const QString& vehicleKind);

    double windSpeed() const { return _windSpeed; }
    void setWindSpeed(double windSpeed);

    double windDirection() const { return _windDirection; }
    void setWindDirection(double windDirection);

    bool active() const { return _active; }
    double timeToHome() const { return _timeToHome; }
    double timeLeft() const { return _timeLeft; }
    Level level() const { return _level; }

signals:
    void vehicleChanged();
    void vehicleKindChanged();
    void windChanged();
    void updated();

private:
    void _update();
    void _announce(Level level);

    QPointer<Vehicle> _vehicle;
    QTimer* _timer = nullptr;
    QString _vehicleKind;
    double _windSpeed = qQNaN();
    double _windDirection = qQNaN();
    bool _active = false;
    double _timeToHome = qQNaN();
    double _timeLeft = qQNaN();
    Level _level = LevelOk;
    Level _announcedLevel = LevelOk;  ///< highest level said this flight
};
