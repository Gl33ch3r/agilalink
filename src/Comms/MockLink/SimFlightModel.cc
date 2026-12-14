#include "SimFlightModel.h"

#include <algorithm>
#include <cmath>
#include <numbers>

#include <QtCore/QFile>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>

#include "QGCLoggingCategory.h"

QGC_LOGGING_CATEGORY(SimFlightModelLog, "Comms.MockLink.SimFlightModel")

namespace {

constexpr double kGravity = 9.80665;
constexpr double kEarthRadius = 6371000.0;
constexpr double kDegToRad = std::numbers::pi / 180.0;
constexpr double kRadToDeg = 180.0 / std::numbers::pi;

/// Throttle which holds cruise speed in level flight; the endurance is quoted there
constexpr double kCruiseThrottle = 0.45;
/// Lift off at this multiple of the stall speed
constexpr double kRotateSpeedFactor = 1.2;
/// A catapult throws the aircraft off at this multiple of the stall speed
constexpr double kLaunchSpeedFactor = 1.3;
/// Height climbed on the runway heading before guidance turns the aircraft
constexpr double kClimbOutHeight = 15.0;
/// Below this height a landing flares
constexpr double kFlareHeight = 4.0;
constexpr double kFlareSinkRate = 0.6;
constexpr double kBrakingDeceleration = 3.0;
/// Climb rate per metre of altitude error
constexpr double kAltitudeGain = 0.25;
/// Turn rate (deg/s) per degree of course error
constexpr double kCourseGain = 0.5;
/// Seconds for the climb rate to settle on its command
constexpr double kClimbRateTimeConstant = 1.0;

double wrap180(double degrees)
{
    degrees = std::fmod(degrees + 180.0, 360.0);
    if (degrees < 0.0) {
        degrees += 360.0;
    }
    return degrees - 180.0;
}

double wrap360(double degrees)
{
    degrees = std::fmod(degrees, 360.0);
    return (degrees < 0.0) ? degrees + 360.0 : degrees;
}

/// North and east metres of @p point from @p origin on a plane tangent at the origin
void toLocal(const QGeoCoordinate& origin, const QGeoCoordinate& point, double& north, double& east)
{
    north = (point.latitude() - origin.latitude()) * kDegToRad * kEarthRadius;
    east =
        (point.longitude() - origin.longitude()) * kDegToRad * kEarthRadius * std::cos(origin.latitude() * kDegToRad);
}

QList<SimAirframe> loadAirframes()
{
    QList<SimAirframe> airframes;

    QFile file(QStringLiteral(":/MockLink/SimAirframes.json"));
    if (!file.open(QIODevice::ReadOnly)) {
        qCWarning(SimFlightModelLog) << "Unable to open" << file.fileName() << file.errorString();
        return airframes;
    }
    QJsonParseError error{};
    const QJsonDocument document = QJsonDocument::fromJson(file.readAll(), &error);
    if (error.error != QJsonParseError::NoError) {
        qCWarning(SimFlightModelLog) << "Unable to parse" << file.fileName() << error.errorString();
        return airframes;
    }

    for (const QJsonValue& value : document.object().value(QStringLiteral("airframes")).toArray()) {
        const QJsonObject object = value.toObject();
        // Missing values keep the defaults
        SimAirframe airframe;
        const auto number = [&object](const char* key, double fallback) {
            return object.value(QLatin1StringView(key)).toDouble(fallback);
        };
        airframe.id = object.value(QStringLiteral("id")).toString();
        airframe.name = object.value(QStringLiteral("name")).toString(airframe.id);
        airframe.launch = (object.value(QStringLiteral("launch")).toString() == QStringLiteral("catapult"))
                              ? SimAirframe::Launch::Catapult
                              : SimAirframe::Launch::Runway;
        airframe.energy = (object.value(QStringLiteral("energy")).toString() == QStringLiteral("fuel"))
                              ? SimAirframe::Energy::Fuel
                              : SimAirframe::Energy::Battery;
        airframe.energyCapacity = number("energyCapacity", airframe.energyCapacity);
        airframe.stallSpeed = number("stallSpeed", airframe.stallSpeed);
        airframe.cruiseSpeed = number("cruiseSpeed", airframe.cruiseSpeed);
        airframe.maxSpeed = number("maxSpeed", airframe.maxSpeed);
        airframe.maxClimbRate = number("maxClimbRate", airframe.maxClimbRate);
        airframe.maxSinkRate = number("maxSinkRate", airframe.maxSinkRate);
        airframe.maxBankDeg = number("maxBankDeg", airframe.maxBankDeg);
        airframe.rollRateDegS = number("rollRateDegS", airframe.rollRateDegS);
        airframe.acceleration = number("acceleration", airframe.acceleration);
        airframe.ceiling = number("ceiling", airframe.ceiling);
        airframe.glideRatio = number("glideRatio", airframe.glideRatio);
        airframe.enduranceSec = number("enduranceHours", airframe.enduranceSec / 3600.0) * 3600.0;

        const bool sane = !airframe.id.isEmpty() && (airframe.stallSpeed > 0.0) &&
                          (airframe.stallSpeed < airframe.cruiseSpeed) && (airframe.cruiseSpeed < airframe.maxSpeed) &&
                          (airframe.maxBankDeg > 0.0) && (airframe.maxBankDeg < 80.0) &&
                          (airframe.acceleration > 0.0) && (airframe.enduranceSec > 0.0) && (airframe.glideRatio > 0.0);
        if (!sane) {
            qCWarning(SimFlightModelLog) << "Skipping airframe with impossible performance" << airframe.id;
            continue;
        }
        airframes.append(airframe);
    }

    return airframes;
}

}  // namespace

const QList<SimAirframe>& SimAirframe::all()
{
    static const QList<SimAirframe> airframes = loadAirframes();
    return airframes;
}

SimAirframe SimAirframe::byId(const QString& id)
{
    const QList<SimAirframe>& airframes = all();
    for (const SimAirframe& airframe : airframes) {
        if (airframe.id == id) {
            return airframe;
        }
    }
    if (!id.isEmpty()) {
        qCWarning(SimFlightModelLog) << "Unknown airframe" << id;
    }
    return airframes.isEmpty() ? SimAirframe{} : airframes.first();
}

SimFlightModel::SimFlightModel(const SimAirframe& airframe, const QGeoCoordinate& home)
    : _airframe(airframe)
    , _groundAltitude(home.altitude())
    , _position(home)
    , _targetAirspeed(airframe.cruiseSpeed)
{}

void SimFlightModel::setIdle()
{
    _setGuidance(Guidance::Idle);
}

void SimFlightModel::flyTo(const QGeoCoordinate& target, double radius)
{
    _setGuidance(Guidance::FlyTo);
    _lineStart = _position;
    _target = target;
    _targetAltitude = std::isnan(target.altitude()) ? _position.altitude() : target.altitude();
    _orbitRadius = (radius < 0.0) ? -std::max(-radius, defaultOrbitRadius()) : std::max(radius, defaultOrbitRadius());
}

void SimFlightModel::loiter(const QGeoCoordinate& center, double radius)
{
    flyTo(center, radius);
    // Already there: the orbit starts at once
    _arrived = true;
}

void SimFlightModel::climbOut(double altitudeAMSL)
{
    _setGuidance(Guidance::ClimbOut);
    _targetAltitude = altitudeAMSL;
    _climbOutCourseDeg = _onGround ? _headingDeg : courseDeg();
}

void SimFlightModel::land(const QGeoCoordinate& touchdown)
{
    _setGuidance(Guidance::Land);
    _lineStart = _position;
    _target = QGeoCoordinate(touchdown.latitude(), touchdown.longitude(), _groundAltitude);
    _landStartAltitude = _position.altitude();
}

void SimFlightModel::setStick(const Stick& stick)
{
    if (_guidance != Guidance::Manual) {
        _setGuidance(Guidance::Manual);
    }
    _stick.roll = std::clamp(stick.roll, -1.0, 1.0);
    _stick.pitch = std::clamp(stick.pitch, -1.0, 1.0);
    _stick.throttle = std::clamp(stick.throttle, 0.0, 1.0);
}

void SimFlightModel::setTargetAirspeed(double airspeed)
{
    _targetAirspeed = std::clamp(airspeed, _airframe.stallSpeed * 1.1, _airframe.maxSpeed);
}

void SimFlightModel::setWind(double speed, double fromDeg)
{
    // The wind blows toward the opposite of where it comes from
    _windNorth = -speed * std::cos(fromDeg * kDegToRad);
    _windEast = -speed * std::sin(fromDeg * kDegToRad);
}

double SimFlightModel::groundSpeed() const
{
    return std::hypot(_northVelocity, _eastVelocity);
}

double SimFlightModel::courseDeg() const
{
    if (groundSpeed() < 0.5) {
        return _headingDeg;
    }
    return wrap360(std::atan2(_eastVelocity, _northVelocity) * kRadToDeg);
}

double SimFlightModel::pitchDeg() const
{
    if (_onGround) {
        return 0.0;
    }
    const double flightPath = std::asin(std::clamp(_climbRate / std::max(_airspeed, 1.0), -1.0, 1.0)) * kRadToDeg;
    const double ratio = _airframe.cruiseSpeed / std::max(_airspeed, 1.0);
    const double angleOfAttack = std::clamp(2.0 * ratio * ratio, 0.0, 12.0);
    return flightPath + angleOfAttack;
}

double SimFlightModel::turnRadius() const
{
    const double speed = std::max(_airspeed, _airframe.stallSpeed);
    return (speed * speed) / (kGravity * std::tan(_airframe.maxBankDeg * kDegToRad));
}

double SimFlightModel::defaultOrbitRadius() const
{
    const double speed = _airframe.cruiseSpeed;
    return std::max(30.0, 1.5 * (speed * speed) / (kGravity * std::tan(_airframe.maxBankDeg * kDegToRad)));
}

void SimFlightModel::step(double dt)
{
    if (dt <= 0.0) {
        return;
    }

    if (_onGround) {
        _stepGround(dt);
    } else {
        _stepAir(dt);
    }

    _energy = std::max(0.0, _energy - (_throttle / (kCruiseThrottle * _airframe.enduranceSec)) * dt);
}

void SimFlightModel::_setGuidance(Guidance guidance)
{
    _guidance = guidance;
    _arrived = false;
    _onOrbit = false;
    _orbitDegrees = 0.0;
    _lastOrbitBearing = std::numeric_limits<double>::quiet_NaN();
}

double SimFlightModel::_climbLimit() const
{
    const double fraction = 1.0 - (_position.altitude() / _airframe.ceiling);
    return _airframe.maxClimbRate * std::clamp(fraction, 0.0, 1.0);
}

double SimFlightModel::_lineCourse(const QGeoCoordinate& from, const QGeoCoordinate& to, bool beyondEnd,
                                   double& alongTrack, double& length) const
{
    double toNorth = 0.0;
    double toEast = 0.0;
    double hereNorth = 0.0;
    double hereEast = 0.0;
    toLocal(from, to, toNorth, toEast);
    toLocal(from, _position, hereNorth, hereEast);

    length = std::hypot(toNorth, toEast);
    if (length < 1.0) {
        alongTrack = 0.0;
        return std::atan2(toEast - hereEast, toNorth - hereNorth) * kRadToDeg;
    }

    // Aim at a point on the line a few seconds ahead, which brings the aircraft onto the line and keeps it there
    const double unitNorth = toNorth / length;
    const double unitEast = toEast / length;
    alongTrack = (hereNorth * unitNorth) + (hereEast * unitEast);
    const double lookAhead = std::max(3.0 * _airspeed, 30.0);
    double aim = std::max(alongTrack + lookAhead, 0.0);
    if (!beyondEnd) {
        aim = std::min(aim, length);
    }
    return std::atan2((aim * unitEast) - hereEast, (aim * unitNorth) - hereNorth) * kRadToDeg;
}

double SimFlightModel::_orbitCourse(double& turnRateFeedForwardDegS)
{
    double north = 0.0;
    double east = 0.0;
    toLocal(_target, _position, north, east);

    const double radius = std::abs(_orbitRadius);
    const double direction = (_orbitRadius < 0.0) ? -1.0 : 1.0;
    const double distance = std::hypot(north, east);
    const double bearingFromCenter = std::atan2(east, north) * kRadToDeg;
    const double radialError = distance - radius;

    // Along the tangent on the circle, turning toward the centre outside it and away from it inside
    const double correction = std::atan2(radialError, std::max(radius * 0.5, 20.0)) * kRadToDeg;
    const double course = bearingFromCenter + direction * (90.0 + correction);

    turnRateFeedForwardDegS = (std::abs(radialError) < radius) ? direction * (_airspeed / radius) * kRadToDeg : 0.0;

    _onOrbit = std::abs(radialError) < std::max(0.2 * radius, 15.0);
    if (_onOrbit) {
        if (!std::isnan(_lastOrbitBearing)) {
            _orbitDegrees += std::abs(wrap180(bearingFromCenter - _lastOrbitBearing));
        }
        _lastOrbitBearing = bearingFromCenter;
    } else {
        _lastOrbitBearing = std::numeric_limits<double>::quiet_NaN();
    }

    return course;
}

double SimFlightModel::_courseToFollow(double& turnRateFeedForwardDegS)
{
    turnRateFeedForwardDegS = 0.0;

    switch (_guidance) {
        case Guidance::FlyTo: {
            if (_arrived) {
                return _orbitCourse(turnRateFeedForwardDegS);
            }
            double alongTrack = 0.0;
            double length = 0.0;
            const double course = _lineCourse(_lineStart, _target, false, alongTrack, length);
            const double acceptance = std::max(20.0, turnRadius());
            if ((_position.distanceTo(_target) < acceptance) || (alongTrack >= length)) {
                _arrived = true;
            }
            return course;
        }
        case Guidance::Land: {
            double alongTrack = 0.0;
            double length = 0.0;
            return _lineCourse(_lineStart, _target, true, alongTrack, length);
        }
        case Guidance::ClimbOut:
            return _climbOutCourseDeg;
        case Guidance::Idle:
        case Guidance::Manual:
            break;
    }

    return courseDeg();
}

void SimFlightModel::_stepGround(double dt)
{
    const bool engine = _energy > 0.0;
    const bool catapult = _airframe.launch == SimAirframe::Launch::Catapult;
    bool liftOff = false;

    switch (_guidance) {
        case Guidance::FlyTo:
        case Guidance::ClimbOut:
            _throttle = engine ? 1.0 : 0.0;
            liftOff = _airspeed >= kRotateSpeedFactor * _airframe.stallSpeed;
            if (catapult && engine) {
                _airspeed = kLaunchSpeedFactor * _airframe.stallSpeed;
                liftOff = true;
            }
            break;
        case Guidance::Manual:
            _throttle = engine ? _stick.throttle : 0.0;
            liftOff = (_airspeed >= kRotateSpeedFactor * _airframe.stallSpeed) && (_stick.pitch < -0.1);
            // Launched once the motor runs up
            if (catapult && (_throttle > 0.5)) {
                _airspeed = kLaunchSpeedFactor * _airframe.stallSpeed;
                liftOff = true;
            }
            break;
        case Guidance::Idle:
        case Guidance::Land:
            _throttle = 0.0;
            break;
    }

    if (_throttle > 0.0) {
        _airspeed = std::min(_airspeed + (_throttle * _airframe.acceleration * dt), _airframe.maxSpeed);
    } else {
        _airspeed = std::max(0.0, _airspeed - (kBrakingDeceleration * dt));
    }

    _rollDeg = 0.0;
    _rollRateDegS = 0.0;
    _yawRateDegS = 0.0;
    _climbRate = 0.0;
    _northVelocity = _airspeed * std::cos(_headingDeg * kDegToRad);
    _eastVelocity = _airspeed * std::sin(_headingDeg * kDegToRad);
    _move(dt);

    if ((_guidance == Guidance::Land) && (_airspeed <= 0.0)) {
        _arrived = true;
    }

    if (liftOff) {
        _onGround = false;
        _takingOff = _guidance != Guidance::Manual;
        _climbRate = 0.5;
    }
}

void SimFlightModel::_stepAir(double dt)
{
    const bool engine = (_energy > 0.0) && (_guidance != Guidance::Idle);
    const double climbLimit = _climbLimit();

    double bankCommand = 0.0;
    double climbCommand = 0.0;
    double airspeedCommand = _targetAirspeed;

    if (_guidance == Guidance::Manual) {
        bankCommand = _stick.roll * _airframe.maxBankDeg;
        climbCommand = -_stick.pitch * ((_stick.pitch > 0.0) ? _airframe.maxSinkRate : climbLimit);
        const double slowest = _airframe.stallSpeed * 1.1;
        airspeedCommand = slowest + (_stick.throttle * (_airframe.maxSpeed - slowest));
    } else if (_guidance != Guidance::Idle) {
        double feedForward = 0.0;
        double course = _courseToFollow(feedForward);
        if (_takingOff) {
            course = _climbOutCourseDeg;
            feedForward = 0.0;
        }
        const double turnRate = (kCourseGain * wrap180(course - courseDeg())) + feedForward;
        bankCommand = std::atan(std::max(_airspeed, 1.0) * turnRate * kDegToRad / kGravity) * kRadToDeg;

        double altitudeTarget = _targetAltitude;
        if (_guidance == Guidance::Land) {
            double alongTrack = 0.0;
            double length = 0.0;
            (void) _lineCourse(_lineStart, _target, true, alongTrack, length);
            const double remaining = (length > 1.0) ? std::clamp((length - alongTrack) / length, 0.0, 1.0) : 0.0;
            altitudeTarget = _groundAltitude + ((_landStartAltitude - _groundAltitude) * remaining);
            airspeedCommand = _airframe.stallSpeed * 1.3;
        }
        climbCommand =
            std::clamp(kAltitudeGain * (altitudeTarget - _position.altitude()), -_airframe.maxSinkRate, climbLimit);
        if (_takingOff) {
            climbCommand = climbLimit;
        }
        if ((_guidance == Guidance::Land) && (heightAboveGround() < kFlareHeight)) {
            climbCommand = -kFlareSinkRate;
        }
    }

    if (!engine) {
        airspeedCommand = _airframe.stallSpeed * 1.3;
        climbCommand = -_airspeed / _airframe.glideRatio;
    }

    bankCommand = std::clamp(bankCommand, -_airframe.maxBankDeg, _airframe.maxBankDeg);
    const double maxRollChange = _airframe.rollRateDegS * dt;
    const double rollChange = std::clamp(bankCommand - _rollDeg, -maxRollChange, maxRollChange);
    _rollDeg += rollChange;
    _rollRateDegS = rollChange / dt;

    const double maxSpeedChange = _airframe.acceleration * dt;
    _airspeed += std::clamp(airspeedCommand - _airspeed, -maxSpeedChange, maxSpeedChange);
    _airspeed = std::clamp(_airspeed, _airframe.stallSpeed, _airframe.maxSpeed);

    _climbRate += (climbCommand - _climbRate) * std::min(1.0, dt / kClimbRateTimeConstant);
    _climbRate = std::min(_climbRate, climbLimit);

    _yawRateDegS = (kGravity * std::tan(_rollDeg * kDegToRad) / _airspeed) * kRadToDeg;
    _headingDeg = wrap360(_headingDeg + (_yawRateDegS * dt));

    if (engine) {
        const double ratio = _airspeed / _airframe.cruiseSpeed;
        _throttle =
            std::clamp((kCruiseThrottle * ratio * ratio) + (0.5 * _climbRate / _airframe.maxClimbRate), 0.0, 1.0);
    } else {
        _throttle = 0.0;
    }

    const double horizontalSpeed = std::sqrt(std::max(0.0, (_airspeed * _airspeed) - (_climbRate * _climbRate)));
    _northVelocity = (horizontalSpeed * std::cos(_headingDeg * kDegToRad)) + _windNorth;
    _eastVelocity = (horizontalSpeed * std::sin(_headingDeg * kDegToRad)) + _windEast;
    _move(dt);

    if (_takingOff && (heightAboveGround() >= kClimbOutHeight)) {
        _takingOff = false;
    }
    if ((_guidance == Guidance::ClimbOut) && (_position.altitude() >= _targetAltitude - 2.0)) {
        _arrived = true;
    }
    if (_position.altitude() <= _groundAltitude) {
        _touchDown();
    }
}

void SimFlightModel::_move(double dt)
{
    const double latitude = _position.latitude() + ((_northVelocity * dt / kEarthRadius) * kRadToDeg);
    const double longitude =
        _position.longitude() +
        ((_eastVelocity * dt / (kEarthRadius * std::cos(_position.latitude() * kDegToRad))) * kRadToDeg);
    const double altitude = std::max(_groundAltitude, _position.altitude() + (_climbRate * dt));
    _position = QGeoCoordinate(latitude, longitude, altitude);
}

void SimFlightModel::_touchDown()
{
    _onGround = true;
    _takingOff = false;
    _climbRate = 0.0;
    _rollDeg = 0.0;
    _position.setAltitude(_groundAltitude);
    // Anything but a landing which meets the ground stops there
    if (_guidance != Guidance::Land) {
        _setGuidance(Guidance::Idle);
    }
}
