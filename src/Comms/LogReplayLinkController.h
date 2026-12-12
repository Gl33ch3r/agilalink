#pragma once

#include <QtCore/QDateTime>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtQmlIntegration/QtQmlIntegration>

class LogReplayLink;

class LogReplayLinkController : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_MOC_INCLUDE("LogReplayLink.h")
    Q_PROPERTY(LogReplayLink    *link           READ    link            WRITE setLink               NOTIFY linkChanged)
    Q_PROPERTY(bool             isPlaying       READ    isPlaying       WRITE setIsPlaying          NOTIFY isPlayingChanged)
    Q_PROPERTY(qreal            percentComplete READ    percentComplete WRITE setPercentComplete    NOTIFY percentCompleteChanged)
    Q_PROPERTY(QString          totalTime       MEMBER  _totalTime                                  NOTIFY totalTimeChanged)
    Q_PROPERTY(QString          playheadTime    MEMBER  _playheadTime                               NOTIFY playheadTimeChanged)
    Q_PROPERTY(qreal            playbackSpeed   MEMBER  _playbackSpeed                              NOTIFY playbackSpeedChanged)
    /// The log's own times, milliseconds since the epoch: 0 until a log is loaded
    Q_PROPERTY(qint64           logStartMSecs   READ    logStartMSecs                               NOTIFY logTimeRangeChanged)
    Q_PROPERTY(qint64           logEndMSecs     READ    logEndMSecs                                 NOTIFY logTimeRangeChanged)
    Q_PROPERTY(qint64           logTimeMSecs    READ    logTimeMSecs                                NOTIFY logTimeMSecsChanged)

public:
    explicit LogReplayLinkController(QObject *parent = nullptr);
    ~LogReplayLinkController();

    LogReplayLink *link() const { return _link; }
    void setLink(LogReplayLink *link);

    bool isPlaying() const { return _isPlaying; }
    void setIsPlaying(bool isPlaying) const;

    qreal percentComplete() const { return _percentComplete; }
    void setPercentComplete(qreal percentComplete) const;

    qint64 logStartMSecs() const { return _logStartMSecs; }
    qint64 logEndMSecs() const { return _logEndMSecs; }
    qint64 logTimeMSecs() const { return _logTimeMSecs; }

    /// When a video recording started, from its name as AgilaLink records them ("yyyy-MM-dd_hh.mm.ss", local time),
    /// else its file's birth time. Milliseconds since the epoch, 0 if unknown.
    Q_INVOKABLE static qint64 videoStartMSecs(const QString &videoFile);
    /// The recording in @a directory that started closest to the log's start, within kVideoSearchMSecs before it up
    /// to its end. "" for none.
    Q_INVOKABLE static QString findVideo(const QString &directory, qint64 logStartMSecs, qint64 logEndMSecs);
    /// findVideo() in the video save folder, for the loaded log
    Q_INVOKABLE QString findVideoForLog() const;

    static constexpr qint64 kVideoSearchMSecs = 5 * 60 * 1000;

signals:
    void isPlayingChanged(bool isPlaying);
    void linkChanged(LogReplayLink *link);
    void percentCompleteChanged(qreal percentComplete);
    void playbackSpeedChanged(qreal playbackSpeed);
    void playheadTimeChanged(const QString &playheadTime);
    void totalTimeChanged(const QString &totalTime);
    void logTimeRangeChanged();
    void logTimeMSecsChanged();

private slots:
    void _currentLogTimeSecs(uint32_t secs);
    void _linkDisconnected() { setLink(nullptr); }
    void _logFileStats(uint32_t logDurationSecs);
    void _playbackAtEnd();
    void _playbackPaused();
    void _playbackPercentCompleteChanged(qreal percentComplete);
    void _playbackStarted();
    void _logTimeUSecs(quint64 timeUSecs);
    void _logTimeRange(quint64 startUSecs, quint64 endUSecs);

private:
    static QString _secondsToHMS(uint32_t seconds);

    /// Sentinel for _playheadSecs meaning "no playhead yet", so a t=0 update is never deduped
    static constexpr int64_t kNoPlayhead = -1;

    bool _isPlaying = false;
    qreal _percentComplete = 0;
    int64_t _playheadSecs = kNoPlayhead;
    qreal _playbackSpeed = 1;
    qint64 _logStartMSecs = 0;
    qint64 _logEndMSecs = 0;
    qint64 _logTimeMSecs = 0;
    QString _playheadTime;
    QString _totalTime;
    QPointer<LogReplayLink> _link;
};
