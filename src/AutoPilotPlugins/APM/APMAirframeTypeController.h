#pragma once

#include <QtCore/QHash>
#include <QtCore/QList>
#include <QtCore/QString>
#include <QtCore/QTimer>
#include <QtCore/QVariantList>
#include <QtQmlIntegration/QtQmlIntegration>

#include "FactPanelController.h"

class Vehicle;

/// Controller for APMAirframeTypePage.qml: which of the airframe types the vehicle is, and the parameters that make
/// it another type of the same firmware. Planes and VTOLs (ArduPlane) differ in Q_ENABLE and in the functions of their
/// servo outputs, copters (ArduCopter) in FRAME_CLASS and FRAME_TYPE, and a boat (ArduRover) in FRAME_CLASS.
class APMAirframeTypeController : public FactPanelController
{
    Q_OBJECT
    QML_ELEMENT

    friend class APMAirframeTypeControllerTest;

    /// Every type, as maps of id, key, family, name, subtitle, image, available and firmwareName
    Q_PROPERTY(QVariantList types        READ types        CONSTANT)
    /// The id of the type the vehicle is, "" for none of them
    Q_PROPERTY(QString      detectedType READ detectedType NOTIFY detectedTypeChanged)
    /// The outputs with a function, as maps of output, name and motor
    Q_PROPERTY(QVariantList outputs      READ outputs      NOTIFY outputsChanged)
    /// Parameters are being written for a change of type, before the reboot
    Q_PROPERTY(bool         applying     READ applying     NOTIFY applyingChanged)

public:
    explicit APMAirframeTypeController(QObject *parent = nullptr);

    enum class Firmware
    {
        Other,
        Plane,
        Copter,
        Heli,
        Rover,
    };

    struct Change
    {
        QString param;
        int value = 0;

        bool operator==(const Change &other) const { return (param == other.param) && (value == other.value); }
    };

    /// Parameter values by name, as the static functions take them
    using Params = QHash<QString, int>;

    static constexpr int kMaxOutputs = 16;
    /// How long the vehicle may take to confirm the parameters before the reboot is given up
    static constexpr int kApplyTimeoutMs = 15000;
    static constexpr int kSettleMs = 300;          ///< Wait after the last write for a late failure report

    static Firmware firmwareOf(const QString &typeId);
    static Firmware firmwareOfVehicle(Vehicle *vehicle);
    static QString detectType(Firmware firmware, const Params &params);
    static QList<Change> changesFor(const QString &typeId, Firmware firmware, const Params &params);

    QVariantList types() const;
    QString detectedType() const;
    QVariantList outputs() const;
    bool applying() const { return _applying; }

    /// The parameters a change to @a typeId sets, as maps of param, value and text. Empty if it needs other firmware.
    Q_INVOKABLE QVariantList changesForType(const QString &typeId) const;
    /// Whether a VTOL type needs a second Apply after the reboot: its QuadPlane parameters appear only once Q_ENABLE is on
    Q_INVOKABLE bool needsSecondApply(const QString &typeId) const;
    /// Whether the vehicle's firmware can be @a typeId
    Q_INVOKABLE bool typeAvailable(const QString &typeId) const;
    /// Writes the parameters of changesForType() and, with @a reboot, reboots the vehicle once it has them all
    Q_INVOKABLE void applyType(const QString &typeId, bool reboot = true);

signals:
    void detectedTypeChanged();
    void outputsChanged();
    void applyingChanged();
    void applyFailed(const QString &reason);

private:
    Firmware _firmware() const;
    Params _params() const;
    QString _changeText(const Change &change) const;
    void _setApplying(bool applying);
    void _pendingWritesChanged(bool pendingWrites);
    void _finishApply();

    QTimer _applyTimer;
    QTimer _settleTimer;           ///< Write failures are reported after the pending count drops
    QStringList _writtenParams;
    bool _writeFailed = false;
    bool _applying = false;
    bool _rebootWhenWritten = true;
};
