#include "SimFlightModelTest.h"

#include <cmath>
#include <functional>
#include <numbers>

#include <QtCore/QRegularExpression>
#include <QtTest/QTest>

#include "SimFlightModel.h"

namespace {

constexpr double kDt = 0.02;
constexpr double kGravity = 9.80665;
const QGeoCoordinate kHome(14.5, 121.0, 10.0);

/// Steps until @p done, at most @p seconds of simulated time. Returns whether @p done happened.
bool runUntil(SimFlightModel& model, double seconds, const std::function<bool()>& done)
{
    for (double time = 0.0; time < seconds; time += kDt) {
        model.step(kDt);
        if (done()) {
            return true;
        }
    }
    return false;
}

void fly(SimFlightModel& model, double seconds)
{
    (void) runUntil(model, seconds, [] { return false; });
}

bool climbTo(SimFlightModel& model, double height)
{
    model.climbOut(kHome.altitude() + height);
    return runUntil(model, 300.0, [&model] { return model.arrived(); });
}

}  // namespace

void SimFlightModelTest::_testTakeoffRollsThenClimbs()
{
    SimFlightModel model(SimAirframe{}, kHome);
    model.climbOut(kHome.altitude() + 50.0);

    double lastSpeed = 0.0;
    const bool liftedOff = runUntil(model, 60.0, [&] {
        if (model.onGround()) {
            // Still rolling: on the ground and gathering speed
            if ((model.heightAboveGround() != 0.0) || (model.airspeed() < lastSpeed)) {
                return true;
            }
            lastSpeed = model.airspeed();
            return false;
        }
        return true;
    });
    QVERIFY(liftedOff);
    QVERIFY(!model.onGround());
    QVERIFY(model.airspeed() >= model.airframe().stallSpeed);
    QVERIFY(model.position().distanceTo(kHome) > 10.0);

    QVERIFY(runUntil(model, 120.0, [&model] { return model.arrived(); }));
    QVERIFY(model.heightAboveGround() > 47.0);
}

void SimFlightModelTest::_testCoordinatedTurnRate()
{
    SimFlightModel model(SimAirframe{}, kHome);
    QVERIFY(climbTo(model, 100.0));

    model.setStick({1.0, 0.0, 0.3});
    fly(model, 10.0);
    QCOMPARE_LE(std::abs(model.rollDeg() - model.airframe().maxBankDeg), 0.5);

    // Turn rate g·tan(bank) / airspeed
    const double bankRad = model.airframe().maxBankDeg * std::numbers::pi / 180.0;
    const double expectedRate = (kGravity * std::tan(bankRad) / model.airspeed()) * 180.0 / std::numbers::pi;
    const double headingBefore = model.headingDeg();
    fly(model, 1.0);
    double turned = model.headingDeg() - headingBefore;
    if (turned < 0.0) {
        turned += 360.0;
    }
    QCOMPARE_LE(std::abs(turned - expectedRate), 0.5);
}

void SimFlightModelTest::_testOrbitHoldsRadius()
{
    SimFlightModel model(SimAirframe{}, kHome);
    QVERIFY(climbTo(model, 100.0));

    QGeoCoordinate center = model.position().atDistanceAndAzimuth(500.0, 90.0);
    center.setAltitude(model.position().altitude());
    model.loiter(center, 100.0);
    QVERIFY(runUntil(model, 300.0, [&model] { return model.orbitDegrees() >= 360.0; }));

    for (double time = 0.0; time < 60.0; time += kDt) {
        model.step(kDt);
        const double distance = model.position().distanceTo(center);
        QVERIFY2((distance > 85.0) && (distance < 115.0), qPrintable(QString::number(distance)));
    }
}

void SimFlightModelTest::_testFlyToWithCrosswind()
{
    SimFlightModel model(SimAirframe{}, kHome);
    model.setWind(8.0, 90.0);
    QVERIFY(climbTo(model, 100.0));

    QGeoCoordinate target = model.position().atDistanceAndAzimuth(2000.0, 45.0);
    target.setAltitude(model.position().altitude());
    model.flyTo(target, 0.0);
    QVERIFY(runUntil(model, 400.0, [&model] { return model.arrived(); }));
    QCOMPARE_LE(model.position().distanceTo(target), model.turnRadius() + 50.0);
}

void SimFlightModelTest::_testClimbStopsAtCeiling()
{
    SimAirframe airframe;
    airframe.ceiling = 500.0;
    SimFlightModel model(airframe, kHome);

    model.climbOut(2000.0);
    double highest = 0.0;
    (void) runUntil(model, 600.0, [&] {
        highest = std::max(highest, model.position().altitude());
        return false;
    });
    QCOMPARE_LE(highest, airframe.ceiling);
    QCOMPARE_GT(highest, airframe.ceiling - 100.0);
}

void SimFlightModelTest::_testNeverSlowerThanStall()
{
    SimFlightModel model(SimAirframe{}, kHome);
    QVERIFY(climbTo(model, 300.0));

    model.setStick({0.0, 0.0, 0.0});
    const bool tooSlow = runUntil(
        model, 30.0, [&model] { return !model.onGround() && (model.airspeed() < model.airframe().stallSpeed); });
    QVERIFY(!tooSlow);
}

void SimFlightModelTest::_testLandsAndStops()
{
    SimFlightModel model(SimAirframe{}, kHome);
    QVERIFY(climbTo(model, 100.0));

    const QGeoCoordinate touchdown = model.position().atDistanceAndAzimuth(2500.0, model.courseDeg());
    model.land(touchdown);

    double sinkAtTouchdown = 0.0;
    QVERIFY(runUntil(model, 600.0, [&] {
        if (!model.onGround()) {
            sinkAtTouchdown = model.climbRate();
        }
        return model.onGround() && model.arrived();
    }));
    QCOMPARE(model.airspeed(), 0.0);
    QCOMPARE_GT(sinkAtTouchdown, -2.0);
    QCOMPARE_LE(model.position().distanceTo(touchdown), 600.0);
}

void SimFlightModelTest::_testEnergyRunsDown()
{
    SimAirframe airframe;
    airframe.enduranceSec = 300.0;
    SimFlightModel model(airframe, kHome);
    QVERIFY(climbTo(model, 100.0));

    QGeoCoordinate far = model.position().atDistanceAndAzimuth(50000.0, 0.0);
    far.setAltitude(model.position().altitude());
    model.flyTo(far, 0.0);
    QVERIFY(runUntil(model, 900.0, [&model] { return model.energy() <= 0.0; }));

    // Out of energy: the engine stops and the aircraft glides down
    fly(model, 5.0);
    QCOMPARE(model.throttle(), 0.0);
    QVERIFY(model.onGround() || (model.climbRate() < 0.0));
}

void SimFlightModelTest::_testAirframesLoad()
{
    const QList<SimAirframe>& airframes = SimAirframe::all();
    QCOMPARE(airframes.count(), 2);

    const SimAirframe albatross = SimAirframe::byId(QStringLiteral("albatross"));
    QCOMPARE(albatross.name, QStringLiteral("Albatross UAS"));
    QCOMPARE(albatross.launch, SimAirframe::Launch::Catapult);
    QCOMPARE(albatross.energy, SimAirframe::Energy::Battery);
    QCOMPARE(albatross.enduranceSec, 4.0 * 3600);

    const SimAirframe reaper = SimAirframe::byId(QStringLiteral("mq9"));
    QCOMPARE(reaper.name, QStringLiteral("MQ-9 Reaper"));
    QCOMPARE(reaper.launch, SimAirframe::Launch::Runway);
    QCOMPARE(reaper.energy, SimAirframe::Energy::Fuel);
    QCOMPARE(reaper.ceiling, 15240.0);
    QCOMPARE_GT(reaper.cruiseSpeed, 4.0 * albatross.cruiseSpeed);

    // Unknown and empty ids fly the first airframe
    expectLogMessage("Comms.MockLink.SimFlightModel", QtWarningMsg,
                     QRegularExpression(QStringLiteral("Unknown airframe")));
    QCOMPARE(SimAirframe::byId(QStringLiteral("nope")).id, airframes.first().id);
    verifyExpectedLogMessage();
    QCOMPARE(SimAirframe::byId(QString()).id, airframes.first().id);
}

void SimFlightModelTest::_testCatapultLaunch()
{
    const SimAirframe albatross = SimAirframe::byId(QStringLiteral("albatross"));
    SimFlightModel model(albatross, kHome);
    model.climbOut(kHome.altitude() + 50.0);

    model.step(kDt);
    QVERIFY(!model.onGround());
    QCOMPARE_GE(model.airspeed(), albatross.stallSpeed);
    QCOMPARE_LE(model.position().distanceTo(kHome), 2.0);
    QVERIFY(runUntil(model, 120.0, [&model] { return model.arrived(); }));
}

void SimFlightModelTest::_testReaperNeedsRoomToFly()
{
    const SimAirframe reaper = SimAirframe::byId(QStringLiteral("mq9"));
    SimFlightModel model(reaper, kHome);

    // A long takeoff roll
    model.climbOut(kHome.altitude() + 500.0);
    QVERIFY(runUntil(model, 120.0, [&model] { return !model.onGround(); }));
    QCOMPARE_GT(model.position().distanceTo(kHome), 400.0);
    QVERIFY(runUntil(model, 300.0, [&model] { return model.arrived(); }));

    // A wide orbit, at the shallow bank of a large aircraft
    QCOMPARE_GT(model.defaultOrbitRadius(), 1000.0);
    QGeoCoordinate center = model.position().atDistanceAndAzimuth(5000.0, 90.0);
    center.setAltitude(model.position().altitude());
    model.loiter(center, 0.0);
    QVERIFY(runUntil(model, 900.0, [&model] { return model.orbitDegrees() >= 360.0; }));
    double tightest = 1e9;
    double steepestBank = 0.0;
    (void) runUntil(model, 120.0, [&] {
        tightest = std::min(tightest, model.position().distanceTo(center));
        steepestBank = std::max(steepestBank, std::abs(model.rollDeg()));
        return false;
    });
    QCOMPARE_GT(tightest, 0.8 * model.defaultOrbitRadius());
    QCOMPARE_LE(steepestBank, reaper.maxBankDeg);
}

UT_REGISTER_TEST(SimFlightModelTest, TestLabel::Unit, TestLabel::Comms)
