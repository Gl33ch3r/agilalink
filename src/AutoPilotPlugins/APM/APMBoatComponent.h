#pragma once

#include "VehicleComponent.h"

/// Boat settings for ArduPilot Rover with the boat frame: how it is steered, how it navigates, pivots and holds
/// position, and what it does when things go wrong
class APMBoatComponent : public VehicleComponent
{
    Q_OBJECT

public:
    explicit APMBoatComponent(Vehicle *vehicle, AutoPilotPlugin *autopilot, QObject *parent = nullptr);

    QStringList setupCompleteChangedTriggerList() const final { return QStringList(); }

    QString name() const final { return _name; }
    QString description() const final { return tr("Steering, navigation, loiter and failsafe settings for a boat."); }
    QString iconResource() const final { return QStringLiteral("/qmlimages/BoatComponentIcon.svg"); }
    bool requiresSetup() const final { return false; }
    bool setupComplete() const final { return true; }
    QUrl setupSource() const final { return QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/APM/APMBoatComponent.qml")); }
    QUrl summaryQmlSource() const final { return QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/APM/APMBoatComponentSummary.qml")); }

private:
    const QString _name = tr("Boat");
};
