#include "APMAirframeTypeController.h"

#include <algorithm>
#include <array>

#include <QtCore/QSet>

#include "ArduCopterFirmwarePlugin.h"
#include "ArduPlaneFirmwarePlugin.h"
#include "ArduRoverFirmwarePlugin.h"
#include "Fact.h"
#include "ParameterManager.h"
#include "QGCLoggingCategory.h"
#include "Vehicle.h"

QGC_LOGGING_CATEGORY(APMAirframeTypeControllerLog, "AutoPilotPlugins.APM.APMAirframeTypeController")

namespace {

// ArduPilot SERVOn_FUNCTION values of the surfaces and motors the airframe types differ in
constexpr int kAileron = 4;
constexpr int kElevator = 19;
constexpr int kRudder = 21;
constexpr int kThrottle = 70;
constexpr int kElevonLeft = 77;
constexpr int kElevonRight = 78;
constexpr int kVTailLeft = 79;
constexpr int kVTailRight = 80;
constexpr int kMotor1 = 33;
constexpr int kQTiltTypeContinuous = 0;
constexpr int kQTiltTypeBicopter = 3;
constexpr int kTriYawServo = 39;     ///< MotorTilt: the tilting rear motor of a tri
constexpr int kTiltFront = 41;       ///< TiltMotorsFront
constexpr int kTiltRear = 45;        ///< TiltMotorsRear
constexpr int kThrottleLeft = 73;
constexpr int kThrottleRight = 74;
constexpr int kTiltFrontLeft = 75;
constexpr int kTiltFrontRight = 76;

constexpr int kRoverFrameBoat = 2;
constexpr int kCopterFrameTypeX = 1;
constexpr int kCopterFrameTypeY6B = 10;

struct AirframeType
{
    const char *id;
    const char *key;         ///< object name suffix: the FRAME_CLASS name ArduPilot gives a copter or boat
    const char *family;      ///< plane, vtol, copter or boat
    const char *name;
    const char *subtitle;
    const char *image;
    int frameClass;          ///< FRAME_CLASS of a copter or boat, 0 for a plane
};

constexpr std::array<AirframeType, 33> kAirframeTypes = {{
    {"planeConv", "PlaneConventional",  "plane",  QT_TRANSLATE_NOOP("APMAirframeTypeController", "Fixed wing"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Conventional tail"), "PlaneConventional", 0},
    {"planeV", "PlaneVTail",     "plane",  QT_TRANSLATE_NOOP("APMAirframeTypeController", "Fixed wing"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "V-tail"),            "PlaneVTail",        0},
    {"planeDelta", "PlaneDelta", "plane",  QT_TRANSLATE_NOOP("APMAirframeTypeController", "Delta wing"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Flying wing, elevons"), "PlaneDelta",     0},
    {"planeTwinBoom", "PlaneTwinBoom", "plane", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Twin boom"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Two booms, two rudders"), "PlaneTwinBoom", 0},
    {"planeTwinMotor", "PlaneTwinMotor", "plane", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Twin motor"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Differential thrust"), "PlaneTwinMotor", 0},
    {"planeGlider", "PlaneGlider", "plane", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Glider"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "No motor"), "PlaneGlider", 0},
    {"vtolConv", "VtolConventional",   "vtol",   QT_TRANSLATE_NOOP("APMAirframeTypeController", "VTOL"),       QT_TRANSLATE_NOOP("APMAirframeTypeController", "Conventional tail"), "VtolConventional",  0},
    {"vtolV", "VtolVTail",      "vtol",   QT_TRANSLATE_NOOP("APMAirframeTypeController", "VTOL"),       QT_TRANSLATE_NOOP("APMAirframeTypeController", "V-tail"),            "VtolVTail",         0},
    {"vtolDelta", "VtolDelta",  "vtol",   QT_TRANSLATE_NOOP("APMAirframeTypeController", "VTOL"),       QT_TRANSLATE_NOOP("APMAirframeTypeController", "Delta wing"),        "VtolDelta",         0},
    {"vtolHexa", "VtolHexa", "vtol", QT_TRANSLATE_NOOP("APMAirframeTypeController", "VTOL hexa"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "6 lift motors"), "VtolHexa", 0},
    {"vtolOcta", "VtolOcta", "vtol", QT_TRANSLATE_NOOP("APMAirframeTypeController", "VTOL octa"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "8 lift motors"), "VtolOcta", 0},
    {"vtolOctaQuad", "VtolOctaQuad", "vtol", QT_TRANSLATE_NOOP("APMAirframeTypeController", "VTOL OctaQuad"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "4 coaxial lift pairs"), "VtolOctaQuad", 0},
    {"vtolY6", "VtolY6", "vtol", QT_TRANSLATE_NOOP("APMAirframeTypeController", "VTOL Y6"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "3 coaxial lift pairs"), "VtolY6", 0},
    {"vtolTiltTri", "VtolTiltTri", "vtol", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Tiltrotor"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Tri: 2 tilting, 1 rear"), "VtolTiltTri", 0},
    {"vtolTiltQuad", "VtolTiltQuad", "vtol", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Tiltrotor"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Quad: motors tilt forward"), "VtolTiltQuad", 0},
    {"vtolTiltBi", "VtolTiltBi", "vtol", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Tiltrotor"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Bicopter"), "VtolTiltBi", 0},
    {"vtolTailsitQuad", "VtolTailsitterQuad", "vtol", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Tailsitter"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Quad, copter motors"), "VtolTailsitterQuad", 0},
    {"vtolTailsitDuo", "VtolTailsitterDuo", "vtol", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Tailsitter"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Duo motor, elevons"), "VtolTailsitterDuo", 0},
    {"quad", "Quad",       "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Quadcopter"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "4 motors"),          "Quad",              1},
    {"hexa", "Hexa",       "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Hexacopter"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "6 motors"),          "Hexa",              2},
    {"octa", "Octa",       "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Octocopter"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "8 motors"),          "Octa",              3},
    {"octaQuad", "OctaQuad",   "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "OctaQuad"),   QT_TRANSLATE_NOOP("APMAirframeTypeController", "X8, coaxial pairs"), "OctaQuad",          4},
    {"y6", "Y6",         "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Y6"),         QT_TRANSLATE_NOOP("APMAirframeTypeController", "3 coaxial pairs"),   "Y6",                5},
    {"tri", "Tri",        "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Tricopter"),  QT_TRANSLATE_NOOP("APMAirframeTypeController", "3 motors, tail servo"), "Tri",             7},
    {"dodecaHexa", "DodecaHexa", "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "DodecaHexa"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "6 coaxial pairs"),   "DodecaHexa",        12},
    {"deca", "Deca",       "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Decacopter"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "10 motors"),         "Deca",              14},
    {"single", "SingleCopter",     "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "SingleCopter"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Ducted, 4 vanes"), "Single",            8},
    {"coax", "CoaxCopter",       "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "CoaxCopter"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Ducted, 2 rotors"),  "Coax",              9},
    {"bi", "BiCopter",         "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "BiCopter"),   QT_TRANSLATE_NOOP("APMAirframeTypeController", "2 tilting motors"),  "Bi",                10},
    {"heli", "Heli",       "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Helicopter"), QT_TRANSLATE_NOOP("APMAirframeTypeController", "Main and tail rotor"), "Heli",            6},
    {"heliDual", "Heli_Dual",   "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "Dual heli"),  QT_TRANSLATE_NOOP("APMAirframeTypeController", "Tandem rotors"),     "HeliDual",          11},
    {"heliQuad", "HeliQuad",   "copter", QT_TRANSLATE_NOOP("APMAirframeTypeController", "HeliQuad"),   QT_TRANSLATE_NOOP("APMAirframeTypeController", "4 variable-pitch rotors"), "HeliQuad",    13},
    {"boat", "Boat",       "boat",   QT_TRANSLATE_NOOP("APMAirframeTypeController", "Boat"),       QT_TRANSLATE_NOOP("APMAirframeTypeController", "Rover boat frame"),  "Boat",              kRoverFrameBoat},
}};

const AirframeType *findType(const QString &typeId)
{
    for (const AirframeType &type : kAirframeTypes) {
        if (typeId == QLatin1String(type.id)) {
            return &type;
        }
    }
    return nullptr;
}

QString servoFunctionParam(int output)
{
    return QStringLiteral("SERVO%1_FUNCTION").arg(output);
}

enum class Surfaces
{
    Conventional,
    VTail,
    Elevons,
    TwinRudder,
    Keep,  ///< the type does not depend on the tail: the surfaces the vehicle has stay
};

/// What makes an ArduPlane airframe type
struct PlaneSpec
{
    const char *id;
    bool vtol;
    Surfaces surfaces;
    int forwardMotors;     ///< 0 none, 1 Throttle, 2 Throttle Left and Right
    int liftMotors;        ///< Motor 1 to n; 3 is a tri: Motor 1, 2 and 4
    int qFrameClass;       ///< Q_FRAME_CLASS, 0 to leave it
    int tilt;              ///< Q_TILT_ENABLE
    int tiltType;          ///< Q_TILT_TYPE, -1 to leave it
    int tailsitter;        ///< Q_TAILSIT_ENABLE
};

constexpr std::array<PlaneSpec, 18> kPlaneSpecs = {{
    {"planeConv",       false, Surfaces::Conventional, 1, 0, 0, 0, -1, 0},
    {"planeV",          false, Surfaces::VTail,        1, 0, 0, 0, -1, 0},
    {"planeDelta",      false, Surfaces::Elevons,      1, 0, 0, 0, -1, 0},
    {"planeTwinBoom",   false, Surfaces::TwinRudder,   1, 0, 0, 0, -1, 0},
    {"planeTwinMotor",  false, Surfaces::Conventional, 2, 0, 0, 0, -1, 0},
    {"planeGlider",     false, Surfaces::Conventional, 0, 0, 0, 0, -1, 0},
    {"vtolConv",        true,  Surfaces::Conventional, 1, 4, 1, 0, -1, 0},
    {"vtolV",           true,  Surfaces::VTail,        1, 4, 1, 0, -1, 0},
    {"vtolDelta",       true,  Surfaces::Elevons,      1, 4, 1, 0, -1, 0},
    {"vtolHexa",        true,  Surfaces::Conventional, 1, 6, 2, 0, -1, 0},
    {"vtolOcta",        true,  Surfaces::Conventional, 1, 8, 3, 0, -1, 0},
    {"vtolOctaQuad",    true,  Surfaces::Conventional, 1, 8, 4, 0, -1, 0},
    {"vtolY6",          true,  Surfaces::Conventional, 1, 6, 5, 0, -1, 0},
    {"vtolTiltTri",     true,  Surfaces::Keep,         0, 3, 7, 1, -1, 0},
    {"vtolTiltQuad",    true,  Surfaces::Keep,         0, 4, 1, 1, -1, 0},
    {"vtolTiltBi",      true,  Surfaces::Keep,         2, 0, 10, 1, 3, 0},
    {"vtolTailsitQuad", true,  Surfaces::Keep,         0, 4, 1, 0, -1, 1},
    {"vtolTailsitDuo",  true,  Surfaces::Elevons,      2, 0, 10, 0, -1, 1},
}};

const PlaneSpec *findPlaneSpec(const QString &typeId)
{
    for (const PlaneSpec &spec : kPlaneSpecs) {
        if (typeId == QLatin1String(spec.id)) {
            return &spec;
        }
    }
    return nullptr;
}

bool isSurfaceFunction(int function)
{
    static const QList<int> surfaces = {kAileron, kElevator, kRudder, kElevonLeft, kElevonRight, kVTailLeft, kVTailRight};
    return surfaces.contains(function);
}

/// The surface, motor and tilt functions a plane type needs, in the order they are given outputs. A function may be
/// there twice, as the rudders of a twin boom are.
QList<int> planeRoles(const PlaneSpec &spec)
{
    QList<int> roles;
    switch (spec.surfaces) {
    case Surfaces::Conventional: roles = {kAileron, kElevator, kRudder}; break;
    case Surfaces::VTail:        roles = {kAileron, kVTailLeft, kVTailRight}; break;
    case Surfaces::Elevons:      roles = {kElevonLeft, kElevonRight}; break;
    case Surfaces::TwinRudder:   roles = {kAileron, kElevator, kRudder, kRudder}; break;
    case Surfaces::Keep:         break;
    }
    if (spec.forwardMotors == 1) {
        roles.append(kThrottle);
    } else if (spec.forwardMotors == 2) {
        roles.append({kThrottleLeft, kThrottleRight});
    }
    if (spec.liftMotors == 3) {
        roles.append({kMotor1, kMotor1 + 1, kMotor1 + 3});
    } else {
        for (int motor = 0; motor < spec.liftMotors; motor++) {
            roles.append(kMotor1 + motor);
        }
    }
    const QLatin1String id(spec.id);
    if (id == QLatin1String("vtolTiltTri")) {
        roles.append({kTiltFront, kTriYawServo});
    } else if (id == QLatin1String("vtolTiltQuad")) {
        roles.append({kTiltFront, kTiltRear});
    } else if (id == QLatin1String("vtolTiltBi")) {
        roles.append({kTiltFrontLeft, kTiltFrontRight});
    }
    return roles;
}

/// The functions whose outputs a role takes over, nearest first: the surface or motor it replaces where it is wired
QList<int> siblingRoles(int role)
{
    switch (role) {
    case kVTailLeft:     return {kElevator, kElevonRight};
    case kVTailRight:    return {kRudder, kElevonRight};
    case kElevator:      return {kVTailLeft, kElevonRight};
    case kRudder:        return {kVTailRight};
    case kElevonLeft:    return {kAileron, kElevator, kVTailLeft};
    case kElevonRight:   return {kAileron, kRudder, kVTailRight, kElevator};
    case kAileron:       return {kElevonLeft, kElevonRight};
    case kThrottle:      return {kThrottleLeft};
    case kThrottleLeft:  return {kThrottle, kMotor1};
    case kThrottleRight: return {kMotor1 + 1};
    case kMotor1:        return {kThrottleLeft};
    case kMotor1 + 1:    return {kThrottleRight};
    default:             return {};
    }
}

int defaultOutput(int role)
{
    switch (role) {
    case kAileron:
    case kElevonLeft:    return 1;
    case kElevator:
    case kVTailLeft:
    case kElevonRight:   return 2;
    case kThrottle:
    case kThrottleLeft:  return 3;
    case kRudder:
    case kVTailRight:
    case kThrottleRight: return 4;
    default:             return ((role >= kMotor1) && (role < kMotor1 + 8)) ? (5 + role - kMotor1) : 0;
    }
}

bool isManagedRole(int function, bool keepSurfaces)
{
    static const QList<int> managed = {kAileron, kElevator, kRudder, kThrottle, kElevonLeft, kElevonRight, kVTailLeft,
                                       kVTailRight, kThrottleLeft, kThrottleRight, kTriYawServo, kTiltFront, kTiltRear,
                                       kTiltFrontLeft, kTiltFrontRight};
    if (keepSurfaces && isSurfaceFunction(function)) {
        return false;
    }
    return managed.contains(function) || ((function >= kMotor1) && (function < kMotor1 + 8));
}

bool isMotorFunction(int function)
{
    return ((function >= 33) && (function <= 44)) || (function == kThrottle) || (function == kThrottleLeft) ||
           (function == kThrottleRight) || ((function >= 82) && (function <= 85));
}

QList<APMAirframeTypeController::Change> planeChanges(const PlaneSpec &spec, const APMAirframeTypeController::Params &params)
{
    QList<APMAirframeTypeController::Change> changes;

    QHash<int, int> functions;  // output -> function, for the outputs the vehicle has
    for (int output = 1; output <= APMAirframeTypeController::kMaxOutputs; output++) {
        const QString name = servoFunctionParam(output);
        if (params.contains(name)) {
            functions[output] = params.value(name);
        }
    }
    QList<int> outputs = functions.keys();
    std::sort(outputs.begin(), outputs.end());

    const bool keepSurfaces = spec.surfaces == Surfaces::Keep;
    const QList<int> roles = planeRoles(spec);
    QHash<int, int> wanted = functions;
    QSet<int> claimed;  // outputs given a role
    const auto unclaimedWith = [&](int function) {
        for (const int output : std::as_const(outputs)) {
            if (!claimed.contains(output) && (wanted.value(output) == function)) {
                return output;
            }
        }
        return 0;
    };
    const auto freeForRole = [&](int output) {
        const int function = wanted.value(output);
        return !claimed.contains(output) &&
               ((function == 0) || (isManagedRole(function, keepSurfaces) && !roles.contains(function)));
    };

    for (const int role : roles) {
        int chosen = unclaimedWith(role);
        if (!chosen) {
            for (const int sibling : siblingRoles(role)) {
                if (!roles.contains(sibling) && isManagedRole(sibling, keepSurfaces)) {
                    chosen = unclaimedWith(sibling);
                }
                if (chosen) {
                    break;
                }
            }
        }
        if (!chosen) {
            const int preferred = defaultOutput(role);
            if (wanted.contains(preferred) && freeForRole(preferred)) {
                chosen = preferred;
            }
        }
        if (!chosen) {
            chosen = unclaimedWith(0);
        }
        if (chosen) {
            wanted[chosen] = role;
            claimed.insert(chosen);
        }
    }

    // Surfaces and motors the type does not have are switched off
    for (const int output : std::as_const(outputs)) {
        const int function = wanted.value(output);
        if (isManagedRole(function, keepSurfaces) && !roles.contains(function)) {
            wanted[output] = 0;
        }
    }

    const auto set = [&](const QString &param, int value) {
        if (params.contains(param) && (params.value(param) != value)) {
            changes.append({param, value});
        }
    };
    set(QStringLiteral("Q_ENABLE"), spec.vtol ? 1 : 0);
    // The other QuadPlane parameters only exist once Q_ENABLE is set and the vehicle rebooted
    if (spec.vtol) {
        if (spec.qFrameClass > 0) {
            set(QStringLiteral("Q_FRAME_CLASS"), spec.qFrameClass);
        }
        set(QStringLiteral("Q_TILT_ENABLE"), spec.tilt);
        if (spec.tilt && (spec.tiltType >= 0)) {
            set(QStringLiteral("Q_TILT_TYPE"), spec.tiltType);
        } else if (spec.tilt && (params.value(QStringLiteral("Q_TILT_TYPE")) == kQTiltTypeBicopter)) {
            // Other tilt types keep the user's choice, but not the bicopter one
            set(QStringLiteral("Q_TILT_TYPE"), kQTiltTypeContinuous);
        }
        set(QStringLiteral("Q_TAILSIT_ENABLE"), spec.tailsitter);
    }
    for (const int output : std::as_const(outputs)) {
        if (wanted.value(output) != functions.value(output)) {
            changes.append({servoFunctionParam(output), wanted.value(output)});
        }
    }
    return changes;
}

}  // namespace

APMAirframeTypeController::APMAirframeTypeController(QObject *parent)
    : FactPanelController(parent)
{
    _applyTimer.setSingleShot(true);
    _applyTimer.setInterval(kApplyTimeoutMs);
    _settleTimer.setSingleShot(true);
    _settleTimer.setInterval(kSettleMs);
    (void) connect(&_settleTimer, &QTimer::timeout, this, &APMAirframeTypeController::_finishApply);
    (void) connect(&_applyTimer, &QTimer::timeout, this, [this]() {
        if (_applying) {
            _settleTimer.stop();
            _setApplying(false);
            setSuppressRebootMessage(false);
            emit applyFailed(tr("The vehicle did not confirm the new parameters, so it was not rebooted."));
        }
    });

    QStringList watched = {QStringLiteral("FRAME_CLASS"), QStringLiteral("FRAME_TYPE"), QStringLiteral("Q_ENABLE"),
                           QStringLiteral("Q_FRAME_CLASS"), QStringLiteral("Q_TAILSIT_ENABLE"),
                           QStringLiteral("Q_TILT_ENABLE"), QStringLiteral("Q_TILT_TYPE")};
    for (int output = 1; output <= kMaxOutputs; output++) {
        watched.append(servoFunctionParam(output));
    }
    for (const QString &name : std::as_const(watched)) {
        if (parameterExists(ParameterManager::defaultComponentId, name)) {
            Fact *const fact = getParameterFact(ParameterManager::defaultComponentId, name);
            (void) connect(fact, &Fact::rawValueChanged, this, &APMAirframeTypeController::detectedTypeChanged);
            (void) connect(fact, &Fact::rawValueChanged, this, &APMAirframeTypeController::outputsChanged);
        }
    }

    if (_vehicle) {
        (void) connect(_vehicle->parameterManager(), &ParameterManager::pendingWritesChanged, this,
                       &APMAirframeTypeController::_pendingWritesChanged);
        (void) connect(_vehicle->parameterManager(), &ParameterManager::_paramSetFailure, this,
                       [this](int componentId, const QString &paramName) {
            if (_applying && (componentId == _vehicle->defaultComponentId()) && _writtenParams.contains(paramName)) {
                qCDebug(APMAirframeTypeControllerLog) << "Write failed for" << paramName;
                _writeFailed = true;
            }
        });
    }
}

APMAirframeTypeController::Firmware APMAirframeTypeController::firmwareOf(const QString &typeId)
{
    const AirframeType *const type = findType(typeId);
    if (!type) {
        return Firmware::Other;
    }
    const QLatin1String family(type->family);
    if ((family == QLatin1String("plane")) || (family == QLatin1String("vtol"))) {
        return Firmware::Plane;
    }
    if (family == QLatin1String("boat")) {
        return Firmware::Rover;
    }
    return typeId.startsWith(QStringLiteral("heli")) ? Firmware::Heli : Firmware::Copter;
}

QString APMAirframeTypeController::detectType(Firmware firmware, const Params &params)
{
    switch (firmware) {
    case Firmware::Plane: {
        bool elevons = false;
        bool vTail = false;
        bool throttle = false;
        bool twinThrottle = false;
        int rudders = 0;
        for (int output = 1; output <= kMaxOutputs; output++) {
            const int function = params.value(servoFunctionParam(output));
            elevons = elevons || (function == kElevonLeft) || (function == kElevonRight);
            vTail = vTail || (function == kVTailLeft) || (function == kVTailRight);
            throttle = throttle || (function == kThrottle);
            twinThrottle = twinThrottle || (function == kThrottleLeft) || (function == kThrottleRight);
            rudders += (function == kRudder) ? 1 : 0;
        }
        if (params.value(QStringLiteral("Q_ENABLE")) > 0) {
            const int frameClass = params.value(QStringLiteral("Q_FRAME_CLASS"));
            if (params.value(QStringLiteral("Q_TAILSIT_ENABLE")) > 0) {
                return (frameClass == 10) ? QStringLiteral("vtolTailsitDuo") : QStringLiteral("vtolTailsitQuad");
            }
            if (params.value(QStringLiteral("Q_TILT_ENABLE")) > 0) {
                if ((params.value(QStringLiteral("Q_TILT_TYPE")) == kQTiltTypeBicopter) || (frameClass == 10)) {
                    return QStringLiteral("vtolTiltBi");
                }
                return (frameClass == 7) ? QStringLiteral("vtolTiltTri") : QStringLiteral("vtolTiltQuad");
            }
            if (elevons) {
                return QStringLiteral("vtolDelta");
            }
            if (vTail) {
                return QStringLiteral("vtolV");
            }
            switch (frameClass) {
            case 2: return QStringLiteral("vtolHexa");
            case 3: return QStringLiteral("vtolOcta");
            case 4: return QStringLiteral("vtolOctaQuad");
            case 5: return QStringLiteral("vtolY6");
            default: return QStringLiteral("vtolConv");
            }
        }
        if (elevons) {
            return QStringLiteral("planeDelta");
        }
        if (vTail) {
            return QStringLiteral("planeV");
        }
        if (twinThrottle) {
            return QStringLiteral("planeTwinMotor");
        }
        if (rudders >= 2) {
            return QStringLiteral("planeTwinBoom");
        }
        return throttle ? QStringLiteral("planeConv") : QStringLiteral("planeGlider");
    }
    case Firmware::Copter:
    case Firmware::Heli:
    case Firmware::Rover: {
        const int frameClass = params.value(QStringLiteral("FRAME_CLASS"));
        for (const AirframeType &type : kAirframeTypes) {
            if ((type.frameClass == frameClass) && (firmwareOf(QLatin1String(type.id)) == firmware)) {
                return QLatin1String(type.id);
            }
        }
        return QString();
    }
    case Firmware::Other:
        break;
    }
    return QString();
}

QList<APMAirframeTypeController::Change> APMAirframeTypeController::changesFor(const QString &typeId, Firmware firmware,
                                                                               const Params &params)
{
    const AirframeType *const type = findType(typeId);
    if (!type || (firmwareOf(typeId) != firmware)) {
        return {};
    }

    if (firmware == Firmware::Plane) {
        const PlaneSpec *const spec = findPlaneSpec(typeId);
        return spec ? planeChanges(*spec, params) : QList<Change>();
    }

    QList<Change> changes;
    // Frames with motor layouts keep theirs if the new frame has it too; a frame not set yet gets the usual layout
    if ((firmware == Firmware::Copter) && params.contains(QStringLiteral("FRAME_TYPE"))) {
        const QString id = QLatin1String(type->id);
        const int frameType = params.value(QStringLiteral("FRAME_TYPE"));
        const bool unset = params.value(QStringLiteral("FRAME_CLASS")) == 0;
        if (id == QStringLiteral("y6")) {
            const bool y6Layout = (frameType == kCopterFrameTypeY6B) || (frameType == kCopterFrameTypeY6B + 1);
            if ((unset || !y6Layout) && (frameType != kCopterFrameTypeY6B)) {
                changes.append({QStringLiteral("FRAME_TYPE"), kCopterFrameTypeY6B});
            }
        } else if ((id == QStringLiteral("quad")) || (id == QStringLiteral("hexa")) || (id == QStringLiteral("octa")) ||
                   (id == QStringLiteral("octaQuad")) || (id == QStringLiteral("dodecaHexa")) ||
                   (id == QStringLiteral("deca"))) {
            const QList<int> layouts = (id == QStringLiteral("quad")) ? QList<int>{0, 1, 2, 3, 4, 5, 12, 13, 14, 16, 17, 18, 19}
                                                                       : QList<int>{0, 1, 2, 3};
            if ((unset || !layouts.contains(frameType)) && (frameType != kCopterFrameTypeX)) {
                changes.append({QStringLiteral("FRAME_TYPE"), kCopterFrameTypeX});
            }
        }
    }
    // FRAME_TYPE goes first, so the frame class arrives with its layout already set
    if (params.contains(QStringLiteral("FRAME_CLASS")) && (params.value(QStringLiteral("FRAME_CLASS")) != type->frameClass)) {
        changes.append({QStringLiteral("FRAME_CLASS"), type->frameClass});
    }
    return changes;
}

QVariantList APMAirframeTypeController::types() const
{
    const Firmware firmware = _firmware();
    QVariantList list;
    for (const AirframeType &type : kAirframeTypes) {
        const QString id = QLatin1String(type.id);
        const Firmware needs = firmwareOf(id);
        QString firmwareName;
        switch (needs) {
        case Firmware::Plane:  firmwareName = QStringLiteral("ArduPlane"); break;
        case Firmware::Copter: firmwareName = QStringLiteral("ArduCopter"); break;
        case Firmware::Heli:   firmwareName = QStringLiteral("ArduCopter Heli"); break;
        case Firmware::Rover:  firmwareName = QStringLiteral("ArduRover"); break;
        case Firmware::Other:  break;
        }
        list.append(QVariantMap{
            {QStringLiteral("id"), id},
            {QStringLiteral("key"), QLatin1String(type.key)},
            {QStringLiteral("family"), QLatin1String(type.family)},
            {QStringLiteral("name"), tr(type.name)},
            {QStringLiteral("subtitle"), tr(type.subtitle)},
            {QStringLiteral("image"), QStringLiteral("/qmlimages/AirframeType%1.svg").arg(QLatin1String(type.image))},
            {QStringLiteral("available"), needs == firmware},
            {QStringLiteral("firmwareName"), firmwareName},
        });
    }
    return list;
}

QString APMAirframeTypeController::detectedType() const
{
    return detectType(_firmware(), _params());
}

QVariantList APMAirframeTypeController::outputs() const
{
    QVariantList list;
    for (int output = 1; output <= kMaxOutputs; output++) {
        const QString name = servoFunctionParam(output);
        if (!parameterExists(ParameterManager::defaultComponentId, name)) {
            continue;
        }
        Fact *const fact = getParameterFact(ParameterManager::defaultComponentId, name);
        const int function = fact->rawValue().toInt();
        if (function == 0) {
            continue;
        }
        list.append(QVariantMap{
            {QStringLiteral("output"), output},
            {QStringLiteral("name"), fact->enumStringValue()},
            {QStringLiteral("motor"), isMotorFunction(function)},
        });
    }
    return list;
}

QVariantList APMAirframeTypeController::changesForType(const QString &typeId) const
{
    QVariantList list;
    for (const Change &change : changesFor(typeId, _firmware(), _params())) {
        list.append(QVariantMap{
            {QStringLiteral("param"), change.param},
            {QStringLiteral("value"), change.value},
            {QStringLiteral("text"), _changeText(change)},
        });
    }
    return list;
}

bool APMAirframeTypeController::needsSecondApply(const QString &typeId) const
{
    const PlaneSpec *const spec = findPlaneSpec(typeId);
    return spec && spec->vtol && typeAvailable(typeId) && !parameterExists(ParameterManager::defaultComponentId,
                                                                             QStringLiteral("Q_FRAME_CLASS"));
}

bool APMAirframeTypeController::typeAvailable(const QString &typeId) const
{
    return firmwareOf(typeId) == _firmware();
}

void APMAirframeTypeController::applyType(const QString &typeId, bool reboot)
{
    if (_applying || !_vehicle) {
        return;
    }
    const QList<Change> changes = changesFor(typeId, _firmware(), _params());
    if (changes.isEmpty()) {
        return;
    }

    QList<Change> writable;
    for (const Change &change : changes) {
        if (parameterExists(ParameterManager::defaultComponentId, change.param)) {
            writable.append(change);
        }
    }
    if (writable.isEmpty()) {
        return;
    }

    qCDebug(APMAirframeTypeControllerLog) << "Changing to" << typeId << "with" << writable.size() << "parameters";
    _rebootWhenWritten = reboot;
    _writeFailed = false;
    _writtenParams.clear();
    // The page reboots the vehicle itself, so the notice asking for a reboot would only get in the way
    setSuppressRebootMessage(reboot);
    _setApplying(true);
    for (const Change &change : std::as_const(writable)) {
        _writtenParams.append(change.param);
        getParameterFact(ParameterManager::defaultComponentId, change.param)->setRawValue(change.value);
    }
    _applyTimer.start();
    // The writes may already be confirmed, or not have started: either way the next check decides
    QTimer::singleShot(0, this, [this]() {
        if (_vehicle) {
            _pendingWritesChanged(_vehicle->parameterManager()->pendingWrites());
        }
    });
}

APMAirframeTypeController::Firmware APMAirframeTypeController::_firmware() const
{
    return firmwareOfVehicle(_vehicle);
}

APMAirframeTypeController::Firmware APMAirframeTypeController::firmwareOfVehicle(Vehicle *vehicle)
{
    if (!vehicle) {
        return Firmware::Other;
    }
    FirmwarePlugin *const plugin = vehicle->firmwarePlugin();
    if (qobject_cast<ArduPlaneFirmwarePlugin *>(plugin)) {
        return Firmware::Plane;
    }
    if (qobject_cast<ArduRoverFirmwarePlugin *>(plugin)) {
        return Firmware::Rover;
    }
    if (qobject_cast<ArduCopterFirmwarePlugin *>(plugin)) {
        return (vehicle->vehicleType() == MAV_TYPE_HELICOPTER) ? Firmware::Heli : Firmware::Copter;
    }
    return Firmware::Other;
}

APMAirframeTypeController::Params APMAirframeTypeController::_params() const
{
    Params params;
    QStringList names = {QStringLiteral("FRAME_CLASS"), QStringLiteral("FRAME_TYPE"), QStringLiteral("Q_ENABLE"),
                         QStringLiteral("Q_FRAME_CLASS"), QStringLiteral("Q_TAILSIT_ENABLE"),
                         QStringLiteral("Q_TILT_ENABLE"), QStringLiteral("Q_TILT_TYPE")};
    for (int output = 1; output <= kMaxOutputs; output++) {
        names.append(servoFunctionParam(output));
    }
    for (const QString &name : std::as_const(names)) {
        if (parameterExists(ParameterManager::defaultComponentId, name)) {
            params[name] = getParameterFact(ParameterManager::defaultComponentId, name)->rawValue().toInt();
        }
    }
    return params;
}

QString APMAirframeTypeController::_changeText(const Change &change) const
{
    QString valueText = QString::number(change.value);
    if (parameterExists(ParameterManager::defaultComponentId, change.param)) {
        const Fact *const fact = getParameterFact(ParameterManager::defaultComponentId, change.param);
        const qsizetype index = fact->enumValues().indexOf(QVariant(change.value));
        if ((index >= 0) && (index < fact->enumStrings().size())) {
            valueText = QStringLiteral("%1 (%2)").arg(fact->enumStrings().at(index)).arg(change.value);
        }
    }
    return QStringLiteral("%1 = %2").arg(change.param, valueText);
}

void APMAirframeTypeController::_setApplying(bool applying)
{
    if (_applying == applying) {
        return;
    }
    _applying = applying;
    emit applyingChanged();
}

void APMAirframeTypeController::_pendingWritesChanged(bool pendingWrites)
{
    if (!_applying || !_vehicle) {
        return;
    }
    if (pendingWrites) {
        _settleTimer.stop();
    } else {
        _settleTimer.start();
    }
}

void APMAirframeTypeController::_finishApply()
{
    if (!_applying || !_vehicle || _vehicle->parameterManager()->pendingWrites()) {
        return;
    }
    _applyTimer.stop();
    _setApplying(false);
    if (_writeFailed) {
        setSuppressRebootMessage(false);
        emit applyFailed(tr("The vehicle rejected some of the new parameters, so it was not rebooted."));
        return;
    }
    if (_rebootWhenWritten) {
        qCDebug(APMAirframeTypeControllerLog) << "Parameters confirmed, rebooting";
        _vehicle->rebootVehicle();
    }
    // After the parameter acknowledgements still being handled, which may ask for the reboot notice
    QTimer::singleShot(0, this, [this]() { setSuppressRebootMessage(false); });
}
