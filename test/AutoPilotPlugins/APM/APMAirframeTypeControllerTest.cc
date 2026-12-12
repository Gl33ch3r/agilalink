#include "APMAirframeTypeControllerTest.h"

#include "APMAirframeTypeController.h"

namespace {

using Firmware = APMAirframeTypeController::Firmware;
using Params = APMAirframeTypeController::Params;
using Change = APMAirframeTypeController::Change;

/// A conventional-tail plane: aileron, elevator, throttle and rudder on outputs 1-4, a second aileron on 5
Params conventionalPlane()
{
    return {{QStringLiteral("Q_ENABLE"), 0},        {QStringLiteral("SERVO1_FUNCTION"), 4},
            {QStringLiteral("SERVO2_FUNCTION"), 19}, {QStringLiteral("SERVO3_FUNCTION"), 70},
            {QStringLiteral("SERVO4_FUNCTION"), 21}, {QStringLiteral("SERVO5_FUNCTION"), 4},
            {QStringLiteral("SERVO6_FUNCTION"), 0},  {QStringLiteral("SERVO7_FUNCTION"), 0},
            {QStringLiteral("SERVO8_FUNCTION"), 0},  {QStringLiteral("SERVO9_FUNCTION"), 0}};
}

}  // namespace

void APMAirframeTypeControllerTest::_detectPlaneTypes()
{
    Params params = conventionalPlane();
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("planeConv"));

    params[QStringLiteral("SERVO2_FUNCTION")] = 79;
    params[QStringLiteral("SERVO4_FUNCTION")] = 80;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("planeV"));
    params[QStringLiteral("Q_ENABLE")] = 1;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("vtolV"));

    params = conventionalPlane();
    params[QStringLiteral("SERVO1_FUNCTION")] = 77;
    params[QStringLiteral("SERVO2_FUNCTION")] = 78;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("planeDelta"));
    params[QStringLiteral("Q_ENABLE")] = 1;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("vtolDelta"));

    // Tailsitters and tiltrotors go by their QuadPlane settings whatever their outputs
    params = conventionalPlane();
    params[QStringLiteral("Q_ENABLE")] = 1;
    params[QStringLiteral("Q_TAILSIT_ENABLE")] = 1;
    params[QStringLiteral("Q_FRAME_CLASS")] = 1;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("vtolTailsitQuad"));
    params[QStringLiteral("Q_FRAME_CLASS")] = 10;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("vtolTailsitDuo"));
    params[QStringLiteral("Q_TAILSIT_ENABLE")] = 0;
    params[QStringLiteral("Q_TILT_ENABLE")] = 1;
    params[QStringLiteral("Q_TILT_TYPE")] = 3;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("vtolTiltBi"));
    params[QStringLiteral("Q_TILT_TYPE")] = 0;
    params[QStringLiteral("Q_FRAME_CLASS")] = 7;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("vtolTiltTri"));
    params[QStringLiteral("Q_FRAME_CLASS")] = 1;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("vtolTiltQuad"));
    params[QStringLiteral("Q_TILT_ENABLE")] = 0;
    params[QStringLiteral("Q_FRAME_CLASS")] = 2;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("vtolHexa"));
    params[QStringLiteral("Q_FRAME_CLASS")] = 5;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("vtolY6"));

    // Planes by their motors and rudders
    params = conventionalPlane();
    params[QStringLiteral("SERVO3_FUNCTION")] = 73;
    params[QStringLiteral("SERVO6_FUNCTION")] = 74;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("planeTwinMotor"));
    params = conventionalPlane();
    params[QStringLiteral("SERVO6_FUNCTION")] = 21;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("planeTwinBoom"));
    params = conventionalPlane();
    params[QStringLiteral("SERVO3_FUNCTION")] = 0;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("planeGlider"));
}

void APMAirframeTypeControllerTest::_detectCopterAndBoat()
{
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Copter, {{QStringLiteral("FRAME_CLASS"), 1}}), QStringLiteral("quad"));
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Copter, {{QStringLiteral("FRAME_CLASS"), 7}}), QStringLiteral("tri"));
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Copter, {{QStringLiteral("FRAME_CLASS"), 14}}), QStringLiteral("deca"));
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Heli, {{QStringLiteral("FRAME_CLASS"), 11}}), QStringLiteral("heliDual"));
    // Not set yet, and a heli frame on the multicopter firmware, are none of the types
    QVERIFY(APMAirframeTypeController::detectType(Firmware::Copter, {{QStringLiteral("FRAME_CLASS"), 0}}).isEmpty());
    QVERIFY(APMAirframeTypeController::detectType(Firmware::Copter, {{QStringLiteral("FRAME_CLASS"), 6}}).isEmpty());

    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Rover, {{QStringLiteral("FRAME_CLASS"), 2}}), QStringLiteral("boat"));
    QVERIFY(APMAirframeTypeController::detectType(Firmware::Rover, {{QStringLiteral("FRAME_CLASS"), 1}}).isEmpty());
}

void APMAirframeTypeControllerTest::_conventionalToVTail()
{
    // The ruddervators take the outputs of the elevator and rudder they replace
    const QList<Change> changes = APMAirframeTypeController::changesFor(QStringLiteral("planeV"), Firmware::Plane, conventionalPlane());
    QCOMPARE(changes, QList<Change>({{QStringLiteral("SERVO2_FUNCTION"), 79}, {QStringLiteral("SERVO4_FUNCTION"), 80}}));
}

void APMAirframeTypeControllerTest::_planeToVtolDelta()
{
    Params params = conventionalPlane();
    params[QStringLiteral("Q_FRAME_CLASS")] = 0;
    const QList<Change> changes = APMAirframeTypeController::changesFor(QStringLiteral("vtolDelta"), Firmware::Plane, params);

    // Elevons on the aileron outputs, the tail switched off, lift motors on the free outputs
    QCOMPARE(changes, QList<Change>({{QStringLiteral("Q_ENABLE"), 1},
                                     {QStringLiteral("Q_FRAME_CLASS"), 1},
                                     {QStringLiteral("SERVO1_FUNCTION"), 77},
                                     {QStringLiteral("SERVO2_FUNCTION"), 0},
                                     {QStringLiteral("SERVO4_FUNCTION"), 0},
                                     {QStringLiteral("SERVO5_FUNCTION"), 78},
                                     {QStringLiteral("SERVO6_FUNCTION"), 33},
                                     {QStringLiteral("SERVO7_FUNCTION"), 34},
                                     {QStringLiteral("SERVO8_FUNCTION"), 35},
                                     {QStringLiteral("SERVO9_FUNCTION"), 36}}));
}

void APMAirframeTypeControllerTest::_vtolToPlaneDropsLiftMotors()
{
    Params params = conventionalPlane();
    params[QStringLiteral("Q_ENABLE")] = 1;
    params[QStringLiteral("SERVO6_FUNCTION")] = 33;
    params[QStringLiteral("SERVO7_FUNCTION")] = 34;
    params[QStringLiteral("SERVO8_FUNCTION")] = 35;
    params[QStringLiteral("SERVO9_FUNCTION")] = 36;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, params), QStringLiteral("vtolConv"));

    const QList<Change> changes = APMAirframeTypeController::changesFor(QStringLiteral("planeConv"), Firmware::Plane, params);
    QCOMPARE(changes, QList<Change>({{QStringLiteral("Q_ENABLE"), 0},
                                     {QStringLiteral("SERVO6_FUNCTION"), 0},
                                     {QStringLiteral("SERVO7_FUNCTION"), 0},
                                     {QStringLiteral("SERVO8_FUNCTION"), 0},
                                     {QStringLiteral("SERVO9_FUNCTION"), 0}}));
}

void APMAirframeTypeControllerTest::_morePlaneTypes()
{
    // A second rudder goes on the first free output
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("planeTwinBoom"), Firmware::Plane, conventionalPlane()),
             QList<Change>({{QStringLiteral("SERVO6_FUNCTION"), 21}}));

    // Twin motors: the left one where the throttle was, the right one on a free output
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("planeTwinMotor"), Firmware::Plane, conventionalPlane()),
             QList<Change>({{QStringLiteral("SERVO3_FUNCTION"), 73}, {QStringLiteral("SERVO6_FUNCTION"), 74}}));

    // A glider has no motor
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("planeGlider"), Firmware::Plane, conventionalPlane()),
             QList<Change>({{QStringLiteral("SERVO3_FUNCTION"), 0}}));
}

void APMAirframeTypeControllerTest::_moreVtolTypes()
{
    // A quad QuadPlane made a hexa: the frame class and two more lift motors
    Params quadPlane = conventionalPlane();
    quadPlane[QStringLiteral("Q_ENABLE")] = 1;
    quadPlane[QStringLiteral("Q_FRAME_CLASS")] = 1;
    quadPlane[QStringLiteral("Q_TILT_ENABLE")] = 0;
    quadPlane[QStringLiteral("Q_TAILSIT_ENABLE")] = 0;
    quadPlane[QStringLiteral("SERVO6_FUNCTION")] = 33;
    quadPlane[QStringLiteral("SERVO7_FUNCTION")] = 34;
    quadPlane[QStringLiteral("SERVO8_FUNCTION")] = 35;
    quadPlane[QStringLiteral("SERVO9_FUNCTION")] = 36;
    quadPlane[QStringLiteral("SERVO10_FUNCTION")] = 0;
    quadPlane[QStringLiteral("SERVO11_FUNCTION")] = 0;
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("vtolHexa"), Firmware::Plane, quadPlane),
             QList<Change>({{QStringLiteral("Q_FRAME_CLASS"), 2},
                            {QStringLiteral("SERVO10_FUNCTION"), 37},
                            {QStringLiteral("SERVO11_FUNCTION"), 38}}));

    // A tilt-quad keeps the tail surfaces, drops the pusher and adds the tilt servos on free outputs
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("vtolTiltQuad"), Firmware::Plane, quadPlane),
             QList<Change>({{QStringLiteral("Q_TILT_ENABLE"), 1},
                            {QStringLiteral("SERVO3_FUNCTION"), 0},
                            {QStringLiteral("SERVO10_FUNCTION"), 41},
                            {QStringLiteral("SERVO11_FUNCTION"), 45}}));

    // A copter-motor tailsitter keeps the surfaces and lift motors, without the pusher
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("vtolTailsitQuad"), Firmware::Plane, quadPlane),
             QList<Change>({{QStringLiteral("Q_TAILSIT_ENABLE"), 1}, {QStringLiteral("SERVO3_FUNCTION"), 0}}));

    // Leaving the tilt bicopter drops its tilt type, which would keep it a bicopter
    Params tiltBi = quadPlane;
    tiltBi[QStringLiteral("Q_FRAME_CLASS")] = 10;
    tiltBi[QStringLiteral("Q_TILT_ENABLE")] = 1;
    tiltBi[QStringLiteral("Q_TILT_TYPE")] = 3;
    QCOMPARE(APMAirframeTypeController::detectType(Firmware::Plane, tiltBi), QStringLiteral("vtolTiltBi"));
    const QList<Change> toTiltQuad = APMAirframeTypeController::changesFor(QStringLiteral("vtolTiltQuad"), Firmware::Plane, tiltBi);
    QVERIFY(toTiltQuad.contains(Change{QStringLiteral("Q_TILT_TYPE"), 0}));
    QVERIFY(toTiltQuad.contains(Change{QStringLiteral("Q_FRAME_CLASS"), 1}));

    // Another tilt type the user chose stays
    Params tiltVectored = tiltBi;
    tiltVectored[QStringLiteral("Q_FRAME_CLASS")] = 7;
    tiltVectored[QStringLiteral("Q_TILT_TYPE")] = 2;
    for (const Change &change : APMAirframeTypeController::changesFor(QStringLiteral("vtolTiltQuad"), Firmware::Plane, tiltVectored)) {
        QVERIFY(change.param != QStringLiteral("Q_TILT_TYPE"));
    }
}

void APMAirframeTypeControllerTest::_copterFrameChanges()
{
    // Nothing to write without the frame parameters
    QVERIFY(APMAirframeTypeController::changesFor(QStringLiteral("hexa"), Firmware::Copter, Params()).isEmpty());

    // A layout the new frame has too is kept
    const Params quadX = {{QStringLiteral("FRAME_CLASS"), 1}, {QStringLiteral("FRAME_TYPE"), 1}};
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("hexa"), Firmware::Copter, quadX),
             QList<Change>({{QStringLiteral("FRAME_CLASS"), 2}}));

    // Y6 has its own layouts
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("y6"), Firmware::Copter, quadX),
             QList<Change>({{QStringLiteral("FRAME_TYPE"), 10}, {QStringLiteral("FRAME_CLASS"), 5}}));

    // A Y6 layout is not a quad one
    const Params y6 = {{QStringLiteral("FRAME_CLASS"), 5}, {QStringLiteral("FRAME_TYPE"), 10}};
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("quad"), Firmware::Copter, y6),
             QList<Change>({{QStringLiteral("FRAME_TYPE"), 1}, {QStringLiteral("FRAME_CLASS"), 1}}));

    // Frames without layouts leave FRAME_TYPE alone
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("tri"), Firmware::Copter, y6),
             QList<Change>({{QStringLiteral("FRAME_CLASS"), 7}}));

    QVERIFY(APMAirframeTypeController::changesFor(QStringLiteral("quad"), Firmware::Copter, quadX).isEmpty());

    // A frame not set yet gets the usual X layout, even where its layout would do
    const Params freshFlash = {{QStringLiteral("FRAME_CLASS"), 0}, {QStringLiteral("FRAME_TYPE"), 0}};
    QCOMPARE(APMAirframeTypeController::changesFor(QStringLiteral("quad"), Firmware::Copter, freshFlash),
             QList<Change>({{QStringLiteral("FRAME_TYPE"), 1}, {QStringLiteral("FRAME_CLASS"), 1}}));
}

void APMAirframeTypeControllerTest::_otherFirmwareHasNoChanges()
{
    QVERIFY(APMAirframeTypeController::changesFor(QStringLiteral("quad"), Firmware::Plane, conventionalPlane()).isEmpty());
    QVERIFY(APMAirframeTypeController::changesFor(QStringLiteral("heli"), Firmware::Copter, {{QStringLiteral("FRAME_CLASS"), 1}}).isEmpty());
    QVERIFY(APMAirframeTypeController::changesFor(QStringLiteral("boat"), Firmware::Copter, {{QStringLiteral("FRAME_CLASS"), 1}}).isEmpty());
    QVERIFY(APMAirframeTypeController::changesFor(QStringLiteral("nothing"), Firmware::Plane, conventionalPlane()).isEmpty());

    QCOMPARE(APMAirframeTypeController::firmwareOf(QStringLiteral("vtolV")), Firmware::Plane);
    QCOMPARE(APMAirframeTypeController::firmwareOf(QStringLiteral("heliQuad")), Firmware::Heli);
    QCOMPARE(APMAirframeTypeController::firmwareOf(QStringLiteral("deca")), Firmware::Copter);
    QCOMPARE(APMAirframeTypeController::firmwareOf(QStringLiteral("boat")), Firmware::Rover);
}

UT_REGISTER_TEST(APMAirframeTypeControllerTest, TestLabel::Unit)
