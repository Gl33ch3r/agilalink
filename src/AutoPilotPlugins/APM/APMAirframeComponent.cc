#include "APMAirframeComponent.h"
#include "APMAirframeTypeController.h"
#include "ParameterManager.h"
#include "Vehicle.h"

APMAirframeComponent::APMAirframeComponent(Vehicle *vehicle, AutoPilotPlugin *autopilot, QObject *parent)
    : VehicleComponent(vehicle, autopilot, AutoPilotPlugin::UnknownVehicleComponent, parent)
{
    ParameterManager *const paramMgr = vehicle->parameterManager();

    if (paramMgr->parameterExists(ParameterManager::defaultComponentId, _frameClassParam)) {
        _frameClassFact = paramMgr->getParameter(ParameterManager::defaultComponentId, _frameClassParam);
        if (vehicle->vehicleType() != MAV_TYPE_HELICOPTER) {
            _requiresFrameSetup = true;
        }
    } else {
        _frameClassFact = nullptr;
    }

    // Planes, copters and boats choose among the airframe types; ground rovers keep the frame class boxes
    switch (APMAirframeTypeController::firmwareOfVehicle(vehicle)) {
    case APMAirframeTypeController::Firmware::Plane:
    case APMAirframeTypeController::Firmware::Copter:
    case APMAirframeTypeController::Firmware::Heli:
        _typeChooser = true;
        break;
    case APMAirframeTypeController::Firmware::Rover:
        _typeChooser = vehicle->boat();
        break;
    case APMAirframeTypeController::Firmware::Other:
        break;
    }
}

QUrl APMAirframeComponent::setupSource() const
{
    if (_typeChooser) {
        return QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/APM/APMAirframeTypePage.qml"));
    }
    return _requiresFrameSetup ? QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/APM/APMAirframeComponent.qml"))
                               : QUrl();
}

QUrl APMAirframeComponent::summaryQmlSource() const
{
    if (_typeChooser) {
        return QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/APM/APMAirframeTypeSummary.qml"));
    }
    return _requiresFrameSetup ? QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/APM/APMAirframeComponentSummary.qml"))
                               : QUrl();
}

QStringList APMAirframeComponent::setupCompleteChangedTriggerList() const
{
    QStringList list;

    if (_requiresFrameSetup) {
        list << _frameClassParam;
    }

    return list;
}

bool APMAirframeComponent::setupComplete() const
{
    return (_requiresFrameSetup ? (_frameClassFact->rawValue().toInt() != 0) : true);
}
