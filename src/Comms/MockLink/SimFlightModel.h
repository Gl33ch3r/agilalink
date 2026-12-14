#pragma once

#include <limits>

#include <QtCore/QList>
#include <QtCore/QLoggingCategory>
#include <QtCore/QString>
#include <QtPositioning/QGeoCoordinate>

Q_DECLARE_LOGGING_CATEGORY(SimFlightModelLog)

/// Performance of a simulated fixed-wing aircraft
struct SimAirframe
{
    enum class Launch
    {
        Runway,    ///< Rolls to its rotate speed
        Catapult,  ///< Leaves the ground at flying speed
    };

    enum class Energy
    {
        Battery,
        Fuel,
    };

    QString id;
    QString name;
    Launch launch = Launch::Runway;
    Energy energy = Energy::Battery;
    double energyCapacity = 10000.0;  ///< mAh of battery or mL of fuel
    double stallSpeed = 11.0;         ///< m/s
    double cruiseSpeed = 18.0;        ///< m/s
    double maxSpeed = 30.0;           ///< m/s
    double maxClimbRate = 5.0;        ///< m/s at sea level, falling to nothing at the ceiling
    double maxSinkRate = 4.0;         ///< m/s
    double maxBankDeg = 45.0;
    double rollRateDegS = 60.0;
    double acceleration = 2.0;         ///< m/s² at full throttle
    double ceiling = 4000.0;           ///< m AMSL
    double glideRatio = 12.0;
    double enduranceSec = 4.0 * 3600;  ///< At cruise

    /// The airframes in SimAirframes.json, in file order
    static const QList<SimAirframe>& all();
    /// The airframe with @p id, or else the first one
    static SimAirframe byId(const QString& id);
};

/// Point-mass fixed-wing flight model with its own guidance: it flies to a point, orbits, climbs out, lands, or
/// follows stick input. Turns are coordinated, so the turn rate is g·tan(bank) / airspeed. The ground is flat at the
/// home altitude. Not thread safe.
class SimFlightModel
{
public:
    /// Stick input: roll and pitch -1..1 (pitch positive is stick forward, nose down), throttle 0..1
    struct Stick
    {
        double roll = 0.0;
        double pitch = 0.0;
        double throttle = 0.0;
    };

    SimFlightModel(const SimAirframe& airframe, const QGeoCoordinate& home);

    const SimAirframe& airframe() const { return _airframe; }

    /// Engine off: stays put on the ground, glides wings level in the air
    void setIdle();
    /// Flies the line from here to @p target (altitude AMSL) then orbits it at @p radius, positive clockwise. A radius
    /// of 0 orbits at the default radius.
    void flyTo(const QGeoCoordinate& target, double radius);
    /// Orbits @p center (altitude AMSL) at @p radius, positive clockwise
    void loiter(const QGeoCoordinate& center, double radius);
    /// Holds the course, climbing to @p altitudeAMSL. From the ground it takes off first.
    void climbOut(double altitudeAMSL);
    /// Glides from here down to @p touchdown, lands and rolls to a stop
    void land(const QGeoCoordinate& touchdown);
    void setStick(const Stick& stick);
    /// Airspeed to fly at under guidance, clamped to the airframe's limits
    void setTargetAirspeed(double airspeed);
    /// Wind speed (m/s) and the direction it blows from (degrees)
    void setWind(double speed, double fromDeg);

    void step(double dt);

    QGeoCoordinate position() const { return _position; }

    double heightAboveGround() const { return _position.altitude() - _groundAltitude; }

    double airspeed() const { return _airspeed; }

    double groundSpeed() const;

    double headingDeg() const { return _headingDeg; }

    double courseDeg() const;

    double rollDeg() const { return _rollDeg; }

    double pitchDeg() const;

    double rollRateDegS() const { return _rollRateDegS; }

    double yawRateDegS() const { return _yawRateDegS; }

    double climbRate() const { return _climbRate; }

    double northVelocity() const { return _northVelocity; }

    double eastVelocity() const { return _eastVelocity; }

    double throttle() const { return _throttle; }

    /// Battery or fuel left, 0..1
    double energy() const { return _energy; }

    bool onGround() const { return _onGround; }

    /// The flyTo target is reached, the climb out altitude is reached, or the landing has stopped
    bool arrived() const { return _arrived; }

    /// On the orbit, within a margin of its radius
    bool onOrbit() const { return _onOrbit; }

    /// Degrees turned on the orbit since it was set
    double orbitDegrees() const { return _orbitDegrees; }

    /// Radius of the tightest turn at the current airspeed
    double turnRadius() const;
    /// Orbit radius used when none is given: the airframe can always fly it
    double defaultOrbitRadius() const;

private:
    enum class Guidance
    {
        Idle,
        FlyTo,  ///< Then orbits the target
        ClimbOut,
        Land,
        Manual,
    };

    void _setGuidance(Guidance guidance);
    double _climbLimit() const;
    double _courseToFollow(double& turnRateFeedForwardDegS);
    double _lineCourse(const QGeoCoordinate& from, const QGeoCoordinate& to, bool beyondEnd, double& alongTrack,
                       double& length) const;
    double _orbitCourse(double& turnRateFeedForwardDegS);
    void _stepGround(double dt);
    void _stepAir(double dt);
    void _move(double dt);
    void _touchDown();

    const SimAirframe _airframe;
    const double _groundAltitude;

    QGeoCoordinate _position;
    double _airspeed = 0.0;
    double _headingDeg = 0.0;
    double _rollDeg = 0.0;
    double _rollRateDegS = 0.0;
    double _yawRateDegS = 0.0;
    double _climbRate = 0.0;
    double _northVelocity = 0.0;
    double _eastVelocity = 0.0;
    double _throttle = 0.0;
    double _energy = 1.0;
    bool _onGround = true;
    bool _takingOff = false;  ///< Climbing out on the runway heading after lift off

    double _windNorth = 0.0;
    double _windEast = 0.0;

    Guidance _guidance = Guidance::Idle;
    QGeoCoordinate _lineStart;
    QGeoCoordinate _target;
    double _targetAltitude = 0.0;
    double _orbitRadius = 0.0;
    double _targetAirspeed = 0.0;
    double _climbOutCourseDeg = 0.0;
    double _landStartAltitude = 0.0;
    Stick _stick;
    bool _arrived = false;
    bool _onOrbit = false;
    double _orbitDegrees = 0.0;
    double _lastOrbitBearing = std::numeric_limits<double>::quiet_NaN();
};
