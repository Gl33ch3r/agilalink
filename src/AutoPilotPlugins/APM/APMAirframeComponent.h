#pragma once

#include "VehicleComponent.h"

class Fact;

class APMAirframeComponent : public VehicleComponent
{
    Q_OBJECT

public:
    explicit APMAirframeComponent(Vehicle *vehicle, AutoPilotPlugin *autopilot, QObject *parent = nullptr);

    QStringList setupCompleteChangedTriggerList() const final;

    QString name() const final { return _name; }
    QString description() const final { return tr("Configure the airframe type that matches your vehicle."); }
    QString iconResource() const final { return QStringLiteral("/qmlimages/AirframeComponentIcon.png"); }
    bool requiresSetup() const final { return _requiresFrameSetup; }
    bool setupComplete() const final;
    QUrl setupSource() const final;
    QUrl summaryQmlSource() const final;

private:
    bool _requiresFrameSetup = false; ///< true: FRAME parameter must be set
    bool _typeChooser = false;        ///< true: the airframe type chooser of APMAirframeTypePage, not the frame class boxes
    const QString _name = tr("Frame");
    Fact *_frameClassFact = nullptr;

    static constexpr const char *_frameClassParam = "FRAME_CLASS";
};
