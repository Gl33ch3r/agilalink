#include "MockLinkFlightSimTest.h"

#include <functional>

#include <QtTest/QTest>

#include "ArduPlaneFirmwarePlugin.h"
#include "MockLinkFlightSim.h"

namespace {

constexpr double kDt = 0.02;
const QGeoCoordinate kHome(14.5, 121.0, 10.0);

mavlink_mission_item_int_t missionItem(uint16_t seq, uint16_t command, const QGeoCoordinate& coordinate, float height,
                                       float param1 = 0.0f, float param2 = 0.0f)
{
    mavlink_mission_item_int_t item{};
    item.seq = seq;
    item.command = command;
    item.frame = MAV_FRAME_GLOBAL_RELATIVE_ALT_INT;
    item.mission_type = MAV_MISSION_TYPE_MISSION;
    item.x = coordinate.isValid() ? static_cast<int32_t>(coordinate.latitude() * 1e7) : 0;
    item.y = coordinate.isValid() ? static_cast<int32_t>(coordinate.longitude() * 1e7) : 0;
    item.z = height;
    item.param1 = param1;
    item.param2 = param2;
    return item;
}

/// Steps in @p mode, armed or not, until @p done or @p seconds pass. Collects the items reached and whether the
/// vehicle asked to disarm.
bool runUntil(MockLinkFlightSim& sim, double seconds, bool armed, uint32_t mode, QList<int>& reached, bool& disarm,
              const std::function<bool()>& done)
{
    for (double time = 0.0; time < seconds; time += kDt) {
        const MockLinkFlightSim::Events events = sim.step(kDt, armed, mode);
        reached.append(events.reachedSeqs);
        disarm = disarm || events.disarm;
        if (done()) {
            return true;
        }
    }
    return false;
}

bool runUntil(MockLinkFlightSim& sim, double seconds, bool armed, uint32_t mode, const std::function<bool()>& done)
{
    QList<int> reached;
    bool disarm = false;
    return runUntil(sim, seconds, armed, mode, reached, disarm, done);
}

/// Takes off in Takeoff mode and climbs to its altitude
bool takeOff(MockLinkFlightSim& sim)
{
    return runUntil(sim, 300.0, true, APMPlaneMode::TAKEOFF,
                    [&sim] { return sim.state().position.altitude() > kHome.altitude() + 48.0; });
}

}  // namespace

void MockLinkFlightSimTest::_testMissionTakesOffFliesAndLands()
{
    MockLinkFlightSim sim(SimAirframe{}, kHome);
    const QGeoCoordinate north = kHome.atDistanceAndAzimuth(1500.0, 0.0);
    const QGeoCoordinate northEast = north.atDistanceAndAzimuth(1000.0, 90.0);
    sim.setMission({
        missionItem(0, MAV_CMD_NAV_WAYPOINT, kHome, 0.0f),
        missionItem(1, MAV_CMD_NAV_TAKEOFF, QGeoCoordinate(), 50.0f),
        missionItem(2, MAV_CMD_NAV_WAYPOINT, north, 80.0f),
        missionItem(3, MAV_CMD_DO_CHANGE_SPEED, QGeoCoordinate(), 0.0f, 0.0f, 22.0f),
        missionItem(4, MAV_CMD_NAV_WAYPOINT, northEast, 80.0f),
        missionItem(5, MAV_CMD_NAV_LAND, kHome, 0.0f),
    });

    QList<int> reached;
    bool disarm = false;
    bool sawCruiseSpeed = false;
    QVERIFY(runUntil(sim, 1200.0, true, APMPlaneMode::AUTO, reached, disarm, [&] {
        sawCruiseSpeed = sawCruiseSpeed || (sim.state().airspeed > 21.0);
        return disarm;
    }));

    QCOMPARE(reached, QList<int>({1, 2, 3, 4, 5}));
    QVERIFY(sawCruiseSpeed);
    const MockLinkFlightSim::State state = sim.state();
    QVERIFY(state.onGround);
    QCOMPARE(state.groundSpeed, 0.0);
    QCOMPARE_LE(state.position.distanceTo(kHome), 800.0);
}

void MockLinkFlightSimTest::_testDoJumpRepeats()
{
    MockLinkFlightSim sim(SimAirframe{}, kHome);
    sim.setMission({
        missionItem(0, MAV_CMD_NAV_WAYPOINT, kHome, 0.0f),
        missionItem(1, MAV_CMD_NAV_TAKEOFF, QGeoCoordinate(), 50.0f),
        missionItem(2, MAV_CMD_NAV_WAYPOINT, kHome.atDistanceAndAzimuth(800.0, 0.0), 60.0f),
        missionItem(3, MAV_CMD_NAV_WAYPOINT, kHome.atDistanceAndAzimuth(800.0, 90.0), 60.0f),
        missionItem(4, MAV_CMD_DO_JUMP, QGeoCoordinate(), 0.0f, 2.0f, 1.0f),
        missionItem(5, MAV_CMD_NAV_LAND, kHome, 0.0f),
    });

    QList<int> reached;
    bool disarm = false;
    QVERIFY(runUntil(sim, 1500.0, true, APMPlaneMode::AUTO, reached, disarm, [&disarm] { return disarm; }));
    QCOMPARE(reached, QList<int>({1, 2, 3, 2, 3, 5}));
}

void MockLinkFlightSimTest::_testGuidedGotoOrbitsTarget()
{
    MockLinkFlightSim sim(SimAirframe{}, kHome);
    QVERIFY(takeOff(sim));

    QGeoCoordinate target = kHome.atDistanceAndAzimuth(1000.0, 200.0);
    target.setAltitude(kHome.altitude() + 80.0);
    sim.guidedGoto(target, 120.0);
    QVERIFY(runUntil(sim, 300.0, true, APMPlaneMode::GUIDED,
                     [&] { return sim.state().position.distanceTo(target) < 200.0; }));

    // Settled on the orbit at the new altitude
    (void) runUntil(sim, 60.0, true, APMPlaneMode::GUIDED, [] { return false; });
    const MockLinkFlightSim::State state = sim.state();
    QCOMPARE_LE(std::abs(state.position.distanceTo(target) - 120.0), 30.0);
    QCOMPARE_LE(std::abs(state.position.altitude() - target.altitude()), 5.0);

    sim.changeAltitude(20.0);
    (void) runUntil(sim, 60.0, true, APMPlaneMode::GUIDED, [] { return false; });
    QCOMPARE_LE(std::abs(sim.state().position.altitude() - (target.altitude() + 20.0)), 5.0);
    QCOMPARE_LE(std::abs(sim.state().position.distanceTo(target) - 120.0), 30.0);
}

void MockLinkFlightSimTest::_testRtlReturnsHome()
{
    MockLinkFlightSim sim(SimAirframe{}, kHome);
    QVERIFY(takeOff(sim));
    QVERIFY(runUntil(sim, 120.0, true, APMPlaneMode::FLY_BY_WIRE_A,
                     [&sim] { return sim.state().position.distanceTo(kHome) > 1000.0; }));

    QVERIFY(runUntil(sim, 300.0, true, APMPlaneMode::RTL,
                     [&sim] { return sim.state().position.distanceTo(kHome) < 150.0; }));
    (void) runUntil(sim, 60.0, true, APMPlaneMode::RTL, [] { return false; });
    QCOMPARE_GT(sim.state().position.altitude(), kHome.altitude() + 95.0);
}

void MockLinkFlightSimTest::_testManualWithoutStick()
{
    MockLinkFlightSim sim(SimAirframe{}, kHome);

    // Parked: no throttle without a stick
    (void) runUntil(sim, 10.0, true, APMPlaneMode::MANUAL, [] { return false; });
    QVERIFY(sim.state().onGround);
    QCOMPARE_LE(sim.state().position.distanceTo(kHome), 1.0);

    // Flying: wings level, holding about its altitude
    QVERIFY(takeOff(sim));
    const double altitude = sim.state().position.altitude();
    (void) runUntil(sim, 20.0, true, APMPlaneMode::FLY_BY_WIRE_A, [] { return false; });
    QCOMPARE_LE(std::abs(sim.state().rollDeg), 1.0);
    QCOMPARE_LE(std::abs(sim.state().position.altitude() - altitude), 10.0);
}

UT_REGISTER_TEST(MockLinkFlightSimTest, TestLabel::Unit, TestLabel::Comms)
