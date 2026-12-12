#pragma once

#include <QtCore/QDateTime>
#include <QtCore/QList>
#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtQmlIntegration/QtQmlIntegration>

class Vehicle;

/// The flight time on a full battery learned from past flights of a vehicle type: each flight's time against the
/// battery it used, kept in the settings. Given a vehicle, it also records that vehicle's flights, from arming to
/// disarming. A drop of the recent flights against the first ones tells of batteries wearing out.
class FlightTimeHistory : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    friend class FlightTimeHistoryTest;

    /// Records the flights of this vehicle
    Q_PROPERTY(Vehicle* vehicle          READ vehicle          WRITE setVehicle      NOTIFY vehicleChanged)
    /// multiRotor, fixedWing, vtol, rover, boat or anything else: the type the flights are recorded and read for
    Q_PROPERTY(QString  vehicleKind      READ vehicleKind      WRITE setVehicleKind  NOTIFY vehicleKindChanged)
    Q_PROPERTY(int      flightCount      READ flightCount                            NOTIFY historyChanged)
    /// s on a full battery from the last kRecentFlights flights, NaN before the first
    Q_PROPERTY(double   learnedEndurance READ learnedEndurance                       NOTIFY historyChanged)
    /// How much longer (+) or shorter (-) the recent flights last than the first ones, in percent; NaN until there
    /// are kTrendFlights flights
    Q_PROPERTY(double   trendPercent     READ trendPercent                           NOTIFY historyChanged)

public:
    explicit FlightTimeHistory(QObject* parent = nullptr);
    ~FlightTimeHistory() override;

    struct Flight
    {
        QDateTime date;
        double seconds = 0;
        double usedPercent = 0;
    };

    struct Summary
    {
        int count = 0;
        double learnedEndurance = qQNaN();
        double trendPercent = qQNaN();
    };

    static constexpr double kMinFlightSeconds = 180;
    static constexpr double kMinUsedPercent = 10;
    static constexpr int kMaxFlights = 30;
    static constexpr int kRecentFlights = 5;
    static constexpr int kTrendFlights = 2 * kRecentFlights;

    /// The flight time on a full battery a flight shows, NaN when it is too short to tell
    static double endurance(const Flight& flight);
    /// The flights kept for a vehicle type, oldest first
    static Summary summarize(const QList<Flight>& flights);

    static QList<Flight> load(const QString& vehicleKind);
    static void save(const QString& vehicleKind, const QList<Flight>& flights);

    /// Sets the flight time setting of the vehicle type to the learned one
    Q_INVOKABLE void applyToSettings();

    Vehicle* vehicle() const;
    void setVehicle(Vehicle* vehicle);

    QString vehicleKind() const { return _vehicleKind; }
    void setVehicleKind(const QString& vehicleKind);

    int flightCount() const { return _summary.count; }
    double learnedEndurance() const { return _summary.learnedEndurance; }
    double trendPercent() const { return _summary.trendPercent; }

signals:
    void vehicleChanged();
    void vehicleKindChanged();
    void historyChanged();

private:
    double _batteryPercent() const;
    void _armedChanged(bool armed);
    void _reload();

    QPointer<Vehicle> _vehicle;
    QString _vehicleKind;
    Summary _summary;
    QDateTime _armedAt;
    double _armedPercent = qQNaN();
};
