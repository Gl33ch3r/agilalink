#pragma once

#include <QtCore/QDateTime>
#include <QtCore/QList>
#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtCore/QTimer>
#include <QtCore/QVariantList>
#include <QtPositioning/QGeoCoordinate>
#include <QtQmlIntegration/QtQmlIntegration>

class Vehicle;

/// The flights flown with this ground station, from arming to disarming: when, how long, how far, how high, the
/// battery used and the track. Kept in the settings, newest first. Given a vehicle, it also records that vehicle's
/// flights; every instance shows a flight as soon as one records it.
class FlightLogBook : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    friend class FlightLogBookTest;

    /// Records the flights of this vehicle
    Q_PROPERTY(Vehicle* vehicle READ vehicle WRITE setVehicle NOTIFY vehicleChanged)
    /// Each flight as { date, title, kind, seconds, distance (m), maxAltitude (m), usedPercent, track: [[lat, lon]] },
    /// newest first
    Q_PROPERTY(QVariantList flights READ flights NOTIFY flightsChanged)
    /// Flight time and distance of the flights in this calendar month
    Q_PROPERTY(double monthSeconds READ monthSeconds NOTIFY flightsChanged)
    Q_PROPERTY(double monthDistance READ monthDistance NOTIFY flightsChanged)

public:
    explicit FlightLogBook(QObject* parent = nullptr);
    ~FlightLogBook() override;

    struct Flight
    {
        QDateTime date;
        QString title;
        QString kind;
        double seconds = 0;
        double distance = 0;
        double maxAltitude = qQNaN();
        double usedPercent = qQNaN();
        QList<QGeoCoordinate> track;
    };

    static constexpr double kMinFlightSeconds = 10;
    static constexpr int kMaxFlights = 100;
    static constexpr int kMaxTrackPoints = 120;
    static constexpr int kTrackIntervalMs = 2000;

    /// At most @p maxPoints of @p track, evenly spaced and keeping the first and the last
    static QList<QGeoCoordinate> thinned(const QList<QGeoCoordinate>& track, int maxPoints);
    /// Length of the track, m
    static double trackLength(const QList<QGeoCoordinate>& track);

    static QList<Flight> load();
    static void save(const QList<Flight>& flights);

    /// Forgets the flight at @p index in flights
    Q_INVOKABLE void removeFlight(int index);

    Vehicle* vehicle() const;
    void setVehicle(Vehicle* vehicle);

    QVariantList flights() const { return _flightsVariant; }

    double monthSeconds() const { return _monthSeconds; }

    double monthDistance() const { return _monthDistance; }

signals:
    void vehicleChanged();
    void flightsChanged();

private:
    double _batteryPercent() const;
    double _altitude() const;
    void _armedChanged(bool armed);
    void _sample();
    void _finish();
    void _reload();

    QPointer<Vehicle> _vehicle;
    QTimer _sampleTimer;
    QList<Flight> _flights;
    QVariantList _flightsVariant;
    double _monthSeconds = 0;
    double _monthDistance = 0;

    bool _recording = false;
    Flight _current;
};
