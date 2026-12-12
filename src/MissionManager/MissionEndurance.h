#pragma once

#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtQmlIntegration/QtQmlIntegration>

class Fact;

/// Whether the battery lasts for a mission: the flight time the Plan View settings give for the vehicle type, down to
/// the low-battery announcement as the reserve kept for landing, against the time the mission takes
class MissionEndurance : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    friend class MissionEnduranceTest;

    Q_PROPERTY(double  missionTime     READ missionTime     WRITE setMissionTime     NOTIFY missionTimeChanged)     ///< s
    /// multiRotor, fixedWing, vtol, rover, boat or anything else for the flight time of other vehicles
    Q_PROPERTY(QString vehicleKind     READ vehicleKind     WRITE setVehicleKind     NOTIFY vehicleKindChanged)
    /// Charge of the battery the mission starts on, NaN for a full one
    Q_PROPERTY(double  batteryPercent  READ batteryPercent  WRITE setBatteryPercent  NOTIFY batteryPercentChanged)
    Q_PROPERTY(double  enduranceTime   READ enduranceTime                            NOTIFY resultChanged)  ///< s on a full battery
    Q_PROPERTY(double  reservePercent  READ reservePercent                           NOTIFY resultChanged)
    Q_PROPERTY(double  availableTime   READ availableTime                            NOTIFY resultChanged)  ///< s before the reserve
    Q_PROPERTY(int     batteriesNeeded READ batteriesNeeded                          NOTIFY resultChanged)  ///< 0 when unknown
    Q_PROPERTY(bool    passed          READ passed                                   NOTIFY resultChanged)

public:
    explicit MissionEndurance(QObject* parent = nullptr);

    struct Result
    {
        double availableTime = 0;
        int batteriesNeeded = 0;
        bool passed = false;
    };

    /// @param batteryPercent charge of the first battery, NaN for a full one; the batteries swapped in are full
    static Result evaluate(double missionTime, double enduranceTime, double batteryPercent, double reservePercent);
    /// The Plan View setting of the flight time on a full battery for a vehicle kind, in minutes
    static Fact* enduranceFact(const QString& vehicleKind);

    double missionTime() const { return _missionTime; }
    void setMissionTime(double missionTime);

    QString vehicleKind() const { return _vehicleKind; }
    void setVehicleKind(const QString& vehicleKind);

    double batteryPercent() const { return _batteryPercent; }
    void setBatteryPercent(double batteryPercent);

    double enduranceTime() const;
    double reservePercent() const;
    double availableTime() const { return _result.availableTime; }
    int batteriesNeeded() const { return _result.batteriesNeeded; }
    bool passed() const { return _result.passed; }

signals:
    void missionTimeChanged();
    void vehicleKindChanged();
    void batteryPercentChanged();
    void resultChanged();

private:
    Fact* _enduranceFact() const;
    void _watchEndurance();
    void _update();

    double _missionTime = 0;
    QString _vehicleKind;
    double _batteryPercent = qQNaN();
    QPointer<Fact> _watchedEndurance;
    Result _result;
};
