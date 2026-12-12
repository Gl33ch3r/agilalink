#pragma once

#include <optional>

#include <QtCore/QByteArray>
#include <QtCore/QDateTime>
#include <QtCore/QList>
#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtCore/QUrl>
#include <QtCore/QVariantList>
#include <QtPositioning/QGeoCoordinate>
#include <QtQmlIntegration/QtQmlIntegration>

class Fact;
class QNetworkAccessManager;
class QNetworkReply;
class QTimer;

/// The weather of the next kHours hours at a place, from Open-Meteo, each hour checked like WeatherCheck checks the
/// weather now: the wind limit of the vehicle type, gusts up to WeatherCheck::kGustFactor times it, and no rain or
/// thunderstorm. Used to find the hours good to fly.
class WeatherForecast : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    friend class WeatherForecastTest;

    Q_PROPERTY(QGeoCoordinate coordinate   READ coordinate   WRITE setCoordinate  NOTIFY coordinateChanged)
    /// multiRotor, fixedWing, vtol, rover, boat or anything else for the limit of other vehicles
    Q_PROPERTY(QString        vehicleKind  READ vehicleKind  WRITE setVehicleKind NOTIFY vehicleKindChanged)
    Q_PROPERTY(bool           enabled      READ enabled                           NOTIFY enabledChanged)
    Q_PROPERTY(bool           loading      READ loading                           NOTIFY loadingChanged)
    /// One map per hour from the current one: time (local), windSpeed, windGusts (m/s), precipitation (mm),
    /// weatherCode and ok
    Q_PROPERTY(QVariantList   hours        READ hours                             NOTIFY hoursChanged)
    /// Index of the first hour of the first run of good hours, -1 when there is none
    Q_PROPERTY(int            windowStart  READ windowStart                       NOTIFY hoursChanged)
    /// Index of the hour after that run
    Q_PROPERTY(int            windowEnd    READ windowEnd                         NOTIFY hoursChanged)
    Q_PROPERTY(QString        errorString  READ errorString                       NOTIFY errorStringChanged)

public:
    /// @param networkManager in place of one of its own: for unit tests
    explicit WeatherForecast(QObject* parent = nullptr, QNetworkAccessManager* networkManager = nullptr);
    ~WeatherForecast() override;

    struct Hour
    {
        QDateTime time;
        double windSpeed = 0;
        double windGusts = 0;
        double precipitation = 0;
        int weatherCode = 0;
        bool ok = false;
    };

    static constexpr int kHours = 12;
    static constexpr double kRainMmPerHour = 1.0;  ///< precipitation in an hour that counts as rain
    static constexpr int kRefreshMs = 30 * 60 * 1000;
    static constexpr int kRetryMs = 2 * 60 * 1000;

    static QUrl requestUrl(const QGeoCoordinate& coordinate);
    /// The hours of an Open-Meteo hourly forecast, not yet checked; nothing if it has none
    static std::optional<QList<Hour>> parseReply(const QByteArray& reply);
    static bool isGoodHour(const Hour& hour, double windLimit);
    /// The first run of good hours as [start, end), {-1, -1} when there is none
    static std::pair<int, int> firstWindow(const QList<Hour>& hours);

    /// Asks for the forecast now
    Q_INVOKABLE void refresh();

    QGeoCoordinate coordinate() const { return _coordinate; }
    void setCoordinate(const QGeoCoordinate& coordinate);

    QString vehicleKind() const { return _vehicleKind; }
    void setVehicleKind(const QString& vehicleKind);

    bool enabled() const;
    bool loading() const { return _reply != nullptr; }
    QVariantList hours() const { return _hoursList; }
    int windowStart() const { return _window.first; }
    int windowEnd() const { return _window.second; }
    QString errorString() const { return _errorString; }

signals:
    void coordinateChanged();
    void vehicleKindChanged();
    void enabledChanged();
    void loadingChanged();
    void hoursChanged();
    void errorStringChanged();

private:
    void _watchWindLimit();
    void _fetch();
    void _replyFinished(QNetworkReply* reply);
    void _cancel();
    void _updateHours();
    void _setErrorString(const QString& errorString);

    QNetworkAccessManager* _networkManager = nullptr;
    QPointer<QNetworkReply> _reply;
    QTimer* _timer = nullptr;
    QGeoCoordinate _coordinate;
    QGeoCoordinate _fetchedCoordinate;
    QString _vehicleKind;
    QPointer<Fact> _watchedLimit;
    QList<Hour> _hours;
    QVariantList _hoursList;
    std::pair<int, int> _window{-1, -1};
    QString _errorString;
};
