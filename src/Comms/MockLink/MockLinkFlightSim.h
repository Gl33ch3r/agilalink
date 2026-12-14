#pragma once

#include <QtCore/QList>
#include <QtCore/QMap>
#include <QtCore/QMutex>
#include <QtPositioning/QGeoCoordinate>

#include "MAVLinkLib.h"
#include "SimFlightModel.h"

/// Flies a MockLink fixed-wing vehicle the way ArduPlane does: its flight modes, guided commands and missions steer a
/// SimFlightModel. Commands arrive on the link's thread while the worker thread steps the model, so each call locks.
class MockLinkFlightSim
{
public:
    /// What the vehicle reports, all from one instant
    struct State
    {
        QGeoCoordinate position;
        double rollDeg = 0.0;
        double pitchDeg = 0.0;
        double headingDeg = 0.0;
        double rollRateDegS = 0.0;
        double yawRateDegS = 0.0;
        double northVelocity = 0.0;
        double eastVelocity = 0.0;
        double climbRate = 0.0;
        double airspeed = 0.0;
        double groundSpeed = 0.0;
        double courseDeg = 0.0;
        double throttle = 0.0;
        double energy = 1.0;
        double enduranceRemainingSec = 0.0;
        bool onGround = true;
        int missionSeq = 0;
        int missionCount = 0;
    };

    /// What happened during a step which the vehicle reports or acts on
    struct Events
    {
        QList<int> reachedSeqs;
        bool disarm = false;  ///< Landed and stopped
    };

    MockLinkFlightSim(const SimAirframe& airframe, const QGeoCoordinate& home);

    /// Never changes, so it needs no lock
    const SimAirframe& airframe() const { return _model.airframe(); }

    /// The uploaded mission, item 0 being home like ArduPilot's
    void setMission(const QList<mavlink_mission_item_int_t>& items);
    void setMissionCurrent(int seq);
    /// Guided mode target: flies there and orbits it at @p radius (positive clockwise, 0 for the default)
    void guidedGoto(const QGeoCoordinate& target, double radius);
    /// Moves the guided target up by @p delta metres
    void changeAltitude(double delta);
    void setManualControl(const mavlink_manual_control_t& manualControl);
    void setTargetAirspeed(double airspeed);
    void setWind(double speed, double fromDeg);

    /// Advances @p dt seconds with the vehicle's current arming state and ArduPlane mode
    Events step(double dt, bool armed, uint32_t customMode);
    State state() const;

private:
    void _enterMode(Events& events);
    bool _manualMode() const;
    void _loiterHere();
    void _returnHome();
    void _startMissionItem(Events& events);
    void _advanceMission(Events& events);
    void _updateMission(Events& events);
    QGeoCoordinate _itemCoordinate(const mavlink_mission_item_int_t& item) const;
    double _itemAltitude(const mavlink_mission_item_int_t& item) const;

    mutable QMutex _mutex;
    SimFlightModel _model;
    const QGeoCoordinate _home;

    bool _armed = false;
    uint32_t _mode = UINT32_MAX;
    double _time = 0.0;

    QList<mavlink_mission_item_int_t> _mission;
    int _missionSeq = 0;
    int _pendingMissionSeq = -1;
    bool _missionDone = false;
    QMap<int, int> _jumpsLeft;
    double _loiterStartTime = -1.0;
    bool _landing = false;
    bool _takeoffLoiter = false;

    QGeoCoordinate _guidedTarget;
    double _guidedRadius = 0.0;
    bool _guidedTargetPending = false;
    bool _guidedTargetActive = false;
    bool _guidedAltitudeOnly = false;

    SimFlightModel::Stick _stick;
    double _stickAge = 1e9;
};
