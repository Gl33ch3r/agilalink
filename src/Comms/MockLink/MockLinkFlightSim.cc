#include "MockLinkFlightSim.h"

#include <algorithm>
#include <cmath>

#include <QtCore/QMutexLocker>

#include "ArduPlaneFirmwarePlugin.h"

namespace {

// ArduPlane's defaults for TKOFF_ALT and RTL_ALTITUDE
constexpr double kTakeoffAltitude = 50.0;
constexpr double kRtlAltitude = 100.0;
/// Without fresh stick input the manual modes hold the wings level
constexpr double kStickTimeout = 1.0;
constexpr double kLoiterAltitudeTolerance = 5.0;

}  // namespace

MockLinkFlightSim::MockLinkFlightSim(const SimAirframe& airframe, const QGeoCoordinate& home)
    : _model(airframe, home)
    , _home(home)
{}

void MockLinkFlightSim::setMission(const QList<mavlink_mission_item_int_t>& items)
{
    QMutexLocker locker(&_mutex);
    _mission = items;
    _jumpsLeft.clear();
    // Like ArduPlane, a new mission in Auto carries on from the current item
    _pendingMissionSeq = _missionSeq;
}

void MockLinkFlightSim::setMissionCurrent(int seq)
{
    QMutexLocker locker(&_mutex);
    _pendingMissionSeq = seq;
}

void MockLinkFlightSim::guidedGoto(const QGeoCoordinate& target, double radius)
{
    QMutexLocker locker(&_mutex);
    _guidedTarget = target;
    if (std::isnan(_guidedTarget.altitude())) {
        _guidedTarget.setAltitude(_model.position().altitude());
    }
    _guidedRadius = radius;
    _guidedTargetPending = true;
    _guidedAltitudeOnly = false;
}

void MockLinkFlightSim::changeAltitude(double delta)
{
    QMutexLocker locker(&_mutex);
    const bool keepTarget = _guidedTargetPending || _guidedTargetActive;
    QGeoCoordinate target = keepTarget ? _guidedTarget : _model.position();
    target.setAltitude(target.altitude() + delta);
    _guidedAltitudeOnly = !_guidedTargetPending || _guidedAltitudeOnly;
    _guidedTarget = target;
    _guidedTargetPending = true;
}

void MockLinkFlightSim::setManualControl(const mavlink_manual_control_t& manualControl)
{
    QMutexLocker locker(&_mutex);
    // INT16_MAX marks an axis which is not sent
    if (manualControl.y != INT16_MAX) {
        _stick.roll = manualControl.y / 1000.0;
    }
    if (manualControl.x != INT16_MAX) {
        _stick.pitch = manualControl.x / 1000.0;
    }
    if (manualControl.z != INT16_MAX) {
        _stick.throttle = manualControl.z / 1000.0;
    }
    _stickAge = 0.0;
}

void MockLinkFlightSim::setTargetAirspeed(double airspeed)
{
    QMutexLocker locker(&_mutex);
    _model.setTargetAirspeed(airspeed);
}

void MockLinkFlightSim::setWind(double speed, double fromDeg)
{
    QMutexLocker locker(&_mutex);
    _model.setWind(speed, fromDeg);
}

MockLinkFlightSim::Events MockLinkFlightSim::step(double dt, bool armed, uint32_t customMode)
{
    QMutexLocker locker(&_mutex);
    Events events;
    _time += dt;
    _stickAge += dt;

    if ((armed != _armed) || (customMode != _mode)) {
        _armed = armed;
        _mode = customMode;
        _enterMode(events);
    }

    if (_pendingMissionSeq >= 0) {
        _missionSeq = _pendingMissionSeq;
        _pendingMissionSeq = -1;
        if (_armed && (_mode == APMPlaneMode::AUTO)) {
            _missionDone = false;
            _startMissionItem(events);
        }
    }

    if (_armed && (_mode == APMPlaneMode::GUIDED) && _guidedTargetPending) {
        if (_guidedAltitudeOnly) {
            _model.loiter(_guidedTarget, _guidedRadius);
        } else {
            _model.flyTo(_guidedTarget, _guidedRadius);
        }
        _guidedTargetPending = false;
        _guidedTargetActive = true;
    }

    if (_armed && (_mode == APMPlaneMode::TAKEOFF) && !_takeoffLoiter && _model.arrived()) {
        // Like ArduPlane, Takeoff mode circles once it reaches its altitude
        _takeoffLoiter = true;
        _loiterHere();
    }

    if (_armed && _manualMode()) {
        SimFlightModel::Stick stick = _stick;
        if (_stickAge > kStickTimeout) {
            // Hands off: wings level at cruise, or parked on the ground
            const SimAirframe& airframe = _model.airframe();
            const double slowest = airframe.stallSpeed * 1.1;
            stick.roll = 0.0;
            stick.pitch = 0.0;
            stick.throttle = _model.onGround() ? 0.0 : (airframe.cruiseSpeed - slowest) / (airframe.maxSpeed - slowest);
        }
        _model.setStick(stick);
    }

    _model.step(dt);

    if (_armed && (_mode == APMPlaneMode::AUTO) && !_missionDone) {
        _updateMission(events);
    }

    if (_landing && _model.onGround() && _model.arrived()) {
        _landing = false;
        events.disarm = true;
    }

    return events;
}

MockLinkFlightSim::State MockLinkFlightSim::state() const
{
    QMutexLocker locker(&_mutex);
    State state;
    state.position = _model.position();
    state.rollDeg = _model.rollDeg();
    state.pitchDeg = _model.pitchDeg();
    state.headingDeg = _model.headingDeg();
    state.rollRateDegS = _model.rollRateDegS();
    state.yawRateDegS = _model.yawRateDegS();
    state.northVelocity = _model.northVelocity();
    state.eastVelocity = _model.eastVelocity();
    state.climbRate = _model.climbRate();
    state.airspeed = _model.airspeed();
    state.groundSpeed = _model.groundSpeed();
    state.courseDeg = _model.courseDeg();
    state.throttle = _model.throttle();
    state.energy = _model.energy();
    state.enduranceRemainingSec = _model.energy() * _model.airframe().enduranceSec;
    state.onGround = _model.onGround();
    state.missionSeq = (_pendingMissionSeq >= 0) ? _pendingMissionSeq : _missionSeq;
    state.missionCount = static_cast<int>(_mission.count());
    return state;
}

void MockLinkFlightSim::_enterMode(Events& events)
{
    _landing = false;
    _takeoffLoiter = false;
    if (_mode != APMPlaneMode::GUIDED) {
        _guidedTargetActive = false;
    }

    if (!_armed) {
        _model.setIdle();
        return;
    }

    switch (_mode) {
        case APMPlaneMode::MANUAL:
        case APMPlaneMode::STABILIZE:
        case APMPlaneMode::TRAINING:
        case APMPlaneMode::ACRO:
        case APMPlaneMode::FLY_BY_WIRE_A:
        case APMPlaneMode::FLY_BY_WIRE_B:
        case APMPlaneMode::CRUISE:
        case APMPlaneMode::AUTOTUNE:
        case APMPlaneMode::THERMAL:
            // step() feeds the stick
            break;
        case APMPlaneMode::AUTO:
            _missionDone = false;
            _startMissionItem(events);
            break;
        case APMPlaneMode::RTL:
            _returnHome();
            break;
        case APMPlaneMode::TAKEOFF:
            _model.climbOut(_home.altitude() + kTakeoffAltitude);
            break;
        case APMPlaneMode::GUIDED:
            if (!_guidedTargetPending) {
                _loiterHere();
                _guidedTarget = _model.position();
                _guidedRadius = 0.0;
                _guidedTargetActive = true;
            }
            break;
        case APMPlaneMode::QLAND:
        case APMPlaneMode::QRTL:
        case APMPlaneMode::AUTOLAND:
            if (_model.onGround()) {
                _model.setIdle();
            } else {
                _model.land(_home);
                _landing = true;
            }
            break;
        case APMPlaneMode::INITIALIZING:
            _model.setIdle();
            break;
        default:
            // Circle, Loiter and the QuadPlane modes this airframe cannot fly hold position
            _loiterHere();
            break;
    }
}

bool MockLinkFlightSim::_manualMode() const
{
    switch (_mode) {
        case APMPlaneMode::MANUAL:
        case APMPlaneMode::STABILIZE:
        case APMPlaneMode::TRAINING:
        case APMPlaneMode::ACRO:
        case APMPlaneMode::FLY_BY_WIRE_A:
        case APMPlaneMode::FLY_BY_WIRE_B:
        case APMPlaneMode::CRUISE:
        case APMPlaneMode::AUTOTUNE:
        case APMPlaneMode::THERMAL:
            return true;
        default:
            return false;
    }
}

void MockLinkFlightSim::_loiterHere()
{
    // Only Auto and Takeoff take off by themselves
    if (_model.onGround()) {
        _model.setIdle();
    } else {
        _model.loiter(_model.position(), 0.0);
    }
}

void MockLinkFlightSim::_returnHome()
{
    if (_model.onGround()) {
        _model.setIdle();
        return;
    }
    const double altitude = std::max(_model.position().altitude(), _home.altitude() + kRtlAltitude);
    _model.flyTo(QGeoCoordinate(_home.latitude(), _home.longitude(), altitude), 0.0);
}

void MockLinkFlightSim::_startMissionItem(Events& events)
{
    _loiterStartTime = -1.0;
    _landing = false;

    // Each pass either starts a navigation item or moves past an item which takes effect at once
    for (int guard = 0; guard < 1000; ++guard) {
        _missionSeq = std::max(_missionSeq, 1);
        if (_missionSeq >= _mission.count()) {
            // ArduPlane flies home at the end of a mission
            _missionDone = true;
            _returnHome();
            return;
        }

        const mavlink_mission_item_int_t& item = _mission.at(_missionSeq);
        switch (item.command) {
            case MAV_CMD_NAV_TAKEOFF:
            case MAV_CMD_NAV_VTOL_TAKEOFF:
                _model.climbOut(_itemAltitude(item));
                return;
            case MAV_CMD_NAV_WAYPOINT:
                _model.flyTo(_itemCoordinate(item), 0.0);
                return;
            case MAV_CMD_NAV_LOITER_UNLIM:
            case MAV_CMD_NAV_LOITER_TURNS:
            case MAV_CMD_NAV_LOITER_TIME:
                _model.flyTo(_itemCoordinate(item), item.param3);
                return;
            case MAV_CMD_NAV_LOITER_TO_ALT:
                _model.flyTo(_itemCoordinate(item), item.param2);
                return;
            case MAV_CMD_NAV_RETURN_TO_LAUNCH:
                _returnHome();
                return;
            case MAV_CMD_NAV_LAND:
            case MAV_CMD_NAV_VTOL_LAND:
                _model.land(_itemCoordinate(item));
                _landing = true;
                return;
            case MAV_CMD_DO_JUMP: {
                const int target = static_cast<int>(item.param1);
                if (!_jumpsLeft.contains(_missionSeq)) {
                    _jumpsLeft[_missionSeq] = static_cast<int>(item.param2);
                }
                int& left = _jumpsLeft[_missionSeq];
                // A repeat count of -1 jumps forever
                if ((left != 0) && (target >= 1) && (target < _mission.count())) {
                    if (left > 0) {
                        left--;
                    }
                    _missionSeq = target;
                } else {
                    _missionSeq++;
                }
                continue;
            }
            case MAV_CMD_DO_CHANGE_SPEED:
                if (item.param2 > 0.0f) {
                    _model.setTargetAirspeed(item.param2);
                }
                break;
            default:
                // Camera, servo and other commands do nothing here; navigation commands it cannot fly are skipped
                break;
        }

        events.reachedSeqs.append(_missionSeq);
        _missionSeq++;
    }
}

void MockLinkFlightSim::_advanceMission(Events& events)
{
    events.reachedSeqs.append(_missionSeq);
    _missionSeq++;
    _startMissionItem(events);
}

void MockLinkFlightSim::_updateMission(Events& events)
{
    if ((_missionSeq < 1) || (_missionSeq >= _mission.count())) {
        return;
    }

    const mavlink_mission_item_int_t& item = _mission.at(_missionSeq);
    switch (item.command) {
        case MAV_CMD_NAV_TAKEOFF:
        case MAV_CMD_NAV_VTOL_TAKEOFF:
        case MAV_CMD_NAV_WAYPOINT:
            if (_model.arrived()) {
                _advanceMission(events);
            }
            break;
        case MAV_CMD_NAV_LOITER_TURNS:
            if (_model.arrived() && (_model.orbitDegrees() >= (360.0 * std::max(item.param1, 0.0f)))) {
                _advanceMission(events);
            }
            break;
        case MAV_CMD_NAV_LOITER_TIME:
            if (_model.arrived() && _model.onOrbit()) {
                if (_loiterStartTime < 0.0) {
                    _loiterStartTime = _time;
                }
                if ((_time - _loiterStartTime) >= item.param1) {
                    _advanceMission(events);
                }
            }
            break;
        case MAV_CMD_NAV_LOITER_TO_ALT:
            if (_model.arrived() &&
                (std::abs(_model.position().altitude() - _itemAltitude(item)) < kLoiterAltitudeTolerance)) {
                _advanceMission(events);
            }
            break;
        case MAV_CMD_NAV_LAND:
        case MAV_CMD_NAV_VTOL_LAND:
            if (_model.onGround() && _model.arrived()) {
                events.reachedSeqs.append(_missionSeq);
                _missionDone = true;
                // Landed: the next flight starts the mission from the beginning
                _missionSeq = 0;
            }
            break;
        default:
            // Loiter unlimited and return to launch never finish
            break;
    }
}

QGeoCoordinate MockLinkFlightSim::_itemCoordinate(const mavlink_mission_item_int_t& item) const
{
    // Like ArduPilot, a zero position means where the aircraft is
    QGeoCoordinate coordinate = _model.position();
    if ((item.x != 0) || (item.y != 0)) {
        coordinate.setLatitude(item.x * 1e-7);
        coordinate.setLongitude(item.y * 1e-7);
    }
    coordinate.setAltitude(_itemAltitude(item));
    return coordinate;
}

double MockLinkFlightSim::_itemAltitude(const mavlink_mission_item_int_t& item) const
{
    if ((item.frame == MAV_FRAME_GLOBAL) || (item.frame == MAV_FRAME_GLOBAL_INT)) {
        return item.z;
    }
    // Relative and terrain frames: the ground is flat at home
    return _home.altitude() + item.z;
}
