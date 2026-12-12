#include "LogReplayLinkController.h"

#include <QtCore/QDir>
#include <QtCore/QFileInfo>

#include "AppSettings.h"
#include "LogReplayLink.h"
#include "QGCLoggingCategory.h"
#include "SettingsManager.h"

QGC_LOGGING_CATEGORY(LogReplayLinkControllerLog, "Comms.LogReplayLinkController")

LogReplayLinkController::LogReplayLinkController(QObject *parent)
    : QObject(parent)
{
    qCDebug(LogReplayLinkControllerLog) << this;
}

LogReplayLinkController::~LogReplayLinkController()
{
    qCDebug(LogReplayLinkControllerLog) << this;
}

void LogReplayLinkController::setLink(LogReplayLink *link)
{
    if (_link) {
        (void) QObject::disconnect(_link, nullptr, this, nullptr);  // link signals -> this
        (void) QObject::disconnect(this, nullptr, _link, nullptr);  // this signals -> link (playbackSpeedChanged)

        _isPlaying = false;
        emit isPlayingChanged(_isPlaying);

        _percentComplete = 0;
        emit percentCompleteChanged(_percentComplete);

        _playheadSecs = kNoPlayhead;
        _playheadTime.clear();
        emit playheadTimeChanged(_playheadTime);

        _totalTime.clear();
        emit totalTimeChanged(_totalTime);

        _logStartMSecs = 0;
        _logEndMSecs = 0;
        emit logTimeRangeChanged();
        _logTimeMSecs = 0;
        emit logTimeMSecsChanged();

        _link = nullptr;
        emit linkChanged(_link);
    }

    if (link) {
        _link = link;

        (void) connect(_link, &LogReplayLink::logFileStats, this, &LogReplayLinkController::_logFileStats);
        (void) connect(_link, &LogReplayLink::playbackStarted, this, &LogReplayLinkController::_playbackStarted);
        (void) connect(_link, &LogReplayLink::playbackPaused, this, &LogReplayLinkController::_playbackPaused);
        (void) connect(_link, &LogReplayLink::playbackPercentCompleteChanged, this, &LogReplayLinkController::_playbackPercentCompleteChanged);
        (void) connect(_link, &LogReplayLink::currentLogTimeSecs, this, &LogReplayLinkController::_currentLogTimeSecs);
        (void) connect(_link, &LogReplayLink::logTimeUSecs, this, &LogReplayLinkController::_logTimeUSecs);
        (void) connect(_link, &LogReplayLink::logTimeRange, this, &LogReplayLinkController::_logTimeRange);
        (void) connect(_link, &LogReplayLink::disconnected, this, &LogReplayLinkController::_linkDisconnected);

        (void) connect(this, &LogReplayLinkController::playbackSpeedChanged, _link, &LogReplayLink::setPlaybackSpeed);

        emit linkChanged(_link);
    }
}

void LogReplayLinkController::setIsPlaying(bool isPlaying) const
{
    if (!_link) {
        return;
    }

    if (isPlaying) {
        _link->play();
    } else {
        _link->pause();
    }
}

void LogReplayLinkController::setPercentComplete(qreal percentComplete) const
{
    if (!_link) {
        return;
    }

    _link->movePlayhead(percentComplete);
}

void LogReplayLinkController::_logFileStats(uint32_t logDurationSecs)
{
    const QString totalTime = _secondsToHMS(logDurationSecs);
    if (totalTime != _totalTime) {
        _totalTime = totalTime;
        emit totalTimeChanged(_totalTime);
    }
}

void LogReplayLinkController::_playbackStarted()
{
    if (!_isPlaying) {
        _isPlaying = true;
        emit isPlayingChanged(_isPlaying);
    }
}

void LogReplayLinkController::_playbackPaused()
{
    if (_isPlaying) {
        _isPlaying = false;
        emit isPlayingChanged(_isPlaying);
    }
}

void LogReplayLinkController::_playbackAtEnd()
{
    if (_isPlaying) {
        _isPlaying = false;
        emit isPlayingChanged(_isPlaying);
    }
}

void LogReplayLinkController::_playbackPercentCompleteChanged(qreal percentComplete)
{
    if (percentComplete != _percentComplete) {
        _percentComplete = percentComplete;
        emit percentCompleteChanged(_percentComplete);
    }
}

void LogReplayLinkController::_currentLogTimeSecs(uint32_t secs)
{
    if (secs != _playheadSecs) {
        _playheadSecs = secs;
        _playheadTime = _secondsToHMS(secs);
        emit playheadTimeChanged(_playheadTime);
    }
}

void LogReplayLinkController::_logTimeUSecs(quint64 timeUSecs)
{
    const qint64 timeMSecs = static_cast<qint64>(timeUSecs / 1000);
    if (timeMSecs != _logTimeMSecs) {
        _logTimeMSecs = timeMSecs;
        emit logTimeMSecsChanged();
    }
}

void LogReplayLinkController::_logTimeRange(quint64 startUSecs, quint64 endUSecs)
{
    _logStartMSecs = static_cast<qint64>(startUSecs / 1000);
    _logEndMSecs = static_cast<qint64>(endUSecs / 1000);
    emit logTimeRangeChanged();
    _logTimeUSecs(startUSecs);
}

qint64 LogReplayLinkController::videoStartMSecs(const QString &videoFile)
{
    const QFileInfo info(videoFile);
    static const QString nameFormat = QStringLiteral("yyyy-MM-dd_hh.mm.ss");
    const QDateTime named = QDateTime::fromString(info.completeBaseName().left(nameFormat.size()), nameFormat);
    if (named.isValid()) {
        return named.toMSecsSinceEpoch();
    }
    const QDateTime born = info.birthTime();
    return born.isValid() ? born.toMSecsSinceEpoch() : 0;
}

QString LogReplayLinkController::findVideo(const QString &directory, qint64 logStartMSecs, qint64 logEndMSecs)
{
    if (directory.isEmpty() || (logStartMSecs <= 0)) {
        return QString();
    }
    const QFileInfoList files = QDir(directory).entryInfoList(
        {QStringLiteral("*.mkv"), QStringLiteral("*.mov"), QStringLiteral("*.mp4")}, QDir::Files | QDir::Readable);

    QString best;
    qint64 bestDistance = 0;
    for (const QFileInfo &file : files) {
        const qint64 start = videoStartMSecs(file.absoluteFilePath());
        if ((start <= 0) || (start < logStartMSecs - kVideoSearchMSecs) || (start > logEndMSecs)) {
            continue;
        }
        const qint64 distance = qAbs(start - logStartMSecs);
        if (best.isEmpty() || (distance < bestDistance)) {
            best = file.absoluteFilePath();
            bestDistance = distance;
        }
    }
    return best;
}

QString LogReplayLinkController::findVideoForLog() const
{
    return findVideo(SettingsManager::instance()->appSettings()->videoSavePath(), _logStartMSecs, _logEndMSecs);
}

QString LogReplayLinkController::_secondsToHMS(uint32_t seconds)
{
    uint32_t secondsPart = seconds;
    uint32_t minutesPart = secondsPart / 60;
    const uint32_t hoursPart = minutesPart / 60;
    secondsPart -= (60 * minutesPart);
    minutesPart -= (60 * hoursPart);

    QString result = QStringLiteral("%2m:%3s").arg(minutesPart, 2, 10, QLatin1Char('0')).arg(secondsPart, 2, 10, QLatin1Char('0'));
    if (hoursPart != 0) {
        (void) result.prepend(QStringLiteral("%1h:").arg(hoursPart, 2, 10, QLatin1Char('0')));
    }

    return result;
}
