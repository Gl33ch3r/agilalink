#pragma once

#include <optional>

#include <QtCore/QByteArray>
#include <QtCore/QDateTime>
#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtCore/QUrl>
#include <QtPositioning/QGeoCoordinate>
#include <QtQmlIntegration/QtQmlIntegration>

class Fact;
class QNetworkAccessManager;
class QNetworkReply;
class QTimer;

/// The current weather at a place, from Open-Meteo, checked against the wind limit the Fly View settings give for
/// the vehicle type: the wind up to the limit, gusts up to kGustFactor times it, and no rain or thunderstorm.
class WeatherCheck : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    friend class WeatherCheckTest;

    /// Where the weather is wanted. Asked again when it moves kRefetchMeters, and every kRefreshMs.
    Q_PROPERTY(QGeoCoordinate coordinate      READ coordinate    WRITE setCoordinate  NOTIFY coordinateChanged)
    /// multiRotor, fixedWing, vtol, rover, boat or anything else for the limit of other vehicles
    Q_PROPERTY(QString        vehicleKind     READ vehicleKind   WRITE setVehicleKind NOTIFY vehicleKindChanged)
    Q_PROPERTY(bool           enabled         READ enabled                            NOTIFY enabledChanged)
    Q_PROPERTY(bool           loading         READ loading                            NOTIFY loadingChanged)
    Q_PROPERTY(bool           valid           READ valid                              NOTIFY conditionsChanged)
    Q_PROPERTY(double         windSpeed       READ windSpeed                          NOTIFY conditionsChanged)  ///< m/s
    Q_PROPERTY(double         windGusts       READ windGusts                          NOTIFY conditionsChanged)  ///< m/s
    Q_PROPERTY(double         windDirection   READ windDirection                      NOTIFY conditionsChanged)  ///< degrees, from
    Q_PROPERTY(double         precipitation   READ precipitation                      NOTIFY conditionsChanged)  ///< mm
    Q_PROPERTY(double         temperature     READ temperature                        NOTIFY conditionsChanged)  ///< °C
    Q_PROPERTY(int            weatherCode     READ weatherCode                        NOTIFY conditionsChanged)  ///< WMO code
    Q_PROPERTY(QString        description     READ description                        NOTIFY conditionsChanged)
    Q_PROPERTY(QDateTime      updated         READ updated                            NOTIFY conditionsChanged)
    Q_PROPERTY(double         windLimit       READ windLimit                          NOTIFY windLimitChanged)   ///< m/s
    Q_PROPERTY(bool           windOk          READ windOk                             NOTIFY verdictChanged)
    Q_PROPERTY(bool           gustsOk         READ gustsOk                            NOTIFY verdictChanged)
    Q_PROPERTY(bool           rainOk          READ rainOk                             NOTIFY verdictChanged)
    Q_PROPERTY(bool           passed          READ passed                             NOTIFY verdictChanged)
    Q_PROPERTY(QString        errorString     READ errorString                        NOTIFY errorStringChanged)

public:
    /// @param networkManager in place of one of its own: for unit tests
    explicit WeatherCheck(QObject* parent = nullptr, QNetworkAccessManager* networkManager = nullptr);
    ~WeatherCheck() override;

    struct Conditions
    {
        double windSpeed = 0;
        double windGusts = 0;
        double windDirection = 0;
        double precipitation = 0;
        double temperature = 0;
        int weatherCode = 0;
    };

    struct Verdict
    {
        bool windOk = true;
        bool gustsOk = true;
        bool rainOk = true;

        bool passed() const { return windOk && gustsOk && rainOk; }
    };

    static constexpr double kGustFactor = 1.5;
    static constexpr double kRainMm = 0.5;  ///< precipitation in the last quarter hour that counts as rain
    static constexpr double kRefetchMeters = 2000;
    static constexpr int kRefreshMs = 10 * 60 * 1000;
    static constexpr int kRetryMs = 60 * 1000;
    static constexpr qint64 kMaxAgeMs = 30 * 60 * 1000;  ///< held conditions older than this no longer count

    static QUrl requestUrl(const QGeoCoordinate& coordinate);
    /// The conditions of an Open-Meteo forecast reply asking for the current values, nothing if it has none
    static std::optional<Conditions> parseReply(const QByteArray& reply);
    static Verdict evaluate(const Conditions& conditions, double windLimit);
    static QString describe(int weatherCode);
    /// True for the WMO codes of a thunderstorm
    static bool isThunderstorm(int weatherCode) { return (weatherCode >= 95) && (weatherCode <= 99); }
    /// The Fly View setting of the wind limit for a vehicle kind
    static Fact* windLimitFact(const QString& vehicleKind);
    /// True when conditions fetched at  updated for  from no longer hold at  now for  here
    static bool isStale(const QDateTime& updated, const QGeoCoordinate& from, const QDateTime& now,
                        const QGeoCoordinate& here);

    /// Asks for the weather now, whether or not the place moved
    Q_INVOKABLE void refresh();

    QGeoCoordinate coordinate() const { return _coordinate; }
    void setCoordinate(const QGeoCoordinate& coordinate);

    QString vehicleKind() const { return _vehicleKind; }
    void setVehicleKind(const QString& vehicleKind);

    bool enabled() const;
    bool loading() const { return _reply != nullptr; }
    bool valid() const { return _conditions.has_value(); }
    double windSpeed() const { return _conditions ? _conditions->windSpeed : qQNaN(); }
    double windGusts() const { return _conditions ? _conditions->windGusts : qQNaN(); }
    double windDirection() const { return _conditions ? _conditions->windDirection : qQNaN(); }
    double precipitation() const { return _conditions ? _conditions->precipitation : qQNaN(); }
    double temperature() const { return _conditions ? _conditions->temperature : qQNaN(); }
    int weatherCode() const { return _conditions ? _conditions->weatherCode : -1; }
    QString description() const { return _conditions ? describe(_conditions->weatherCode) : QString(); }
    QDateTime updated() const { return _updated; }
    double windLimit() const;
    bool windOk() const { return _verdict.windOk; }
    bool gustsOk() const { return _verdict.gustsOk; }
    bool rainOk() const { return _verdict.rainOk; }
    bool passed() const { return valid() && _verdict.passed(); }
    QString errorString() const { return _errorString; }

signals:
    void coordinateChanged();
    void vehicleKindChanged();
    void enabledChanged();
    void loadingChanged();
    void conditionsChanged();
    void windLimitChanged();
    void verdictChanged();
    void errorStringChanged();

private:
    Fact* _windLimitFact() const;
    void _watchWindLimit();
    void _fetch();
    void _replyFinished(QNetworkReply* reply);
    void _cancel();
    void _updateVerdict();
    void _setErrorString(const QString& errorString);

    QNetworkAccessManager* _networkManager = nullptr;
    QPointer<QNetworkReply> _reply;
    QTimer* _timer = nullptr;
    QGeoCoordinate _coordinate;
    QGeoCoordinate _fetchedCoordinate;  ///< where the weather was last asked for
    QGeoCoordinate _conditionsCoordinate;  ///< where the conditions held are from
    QString _vehicleKind;
    QPointer<Fact> _watchedLimit;
    std::optional<Conditions> _conditions;
    QDateTime _updated;
    Verdict _verdict;
    QString _errorString;
};
