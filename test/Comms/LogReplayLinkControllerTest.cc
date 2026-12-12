#include "LogReplayLinkControllerTest.h"

#include <QtCore/QDateTime>
#include <QtCore/QFile>
#include <QtCore/QTemporaryDir>

#include "LogReplayLink.h"
#include "LogReplayLinkController.h"

// Signals are emitted on the links directly rather than playing back a real log file:
// the controller only reacts to link signals, so this keeps the tests deterministic.

void LogReplayLinkControllerTest::_testStateTracksLinkSignals()
{
    SharedLinkConfigurationPtr config = std::make_shared<LogReplayConfiguration>(QStringLiteral("LogReplayLinkControllerTest"));
    LogReplayLink link(config);
    LogReplayLinkController controller;

    controller.setLink(&link);
    QCOMPARE(controller.link(), &link);

    // The very first playhead update at t=0 must not be dropped by the dedup guard
    // (0 previously doubled as both the initial sentinel and a legitimate time value).
    emit link.currentLogTimeSecs(0);
    QCOMPARE(controller.property("playheadTime").toString(), QStringLiteral("00m:00s"));

    emit link.logFileStats(3661);
    emit link.playbackStarted();
    emit link.playbackPercentCompleteChanged(0.5);
    emit link.currentLogTimeSecs(90);

    QCOMPARE(controller.property("totalTime").toString(), QStringLiteral("01h:01m:01s"));
    QVERIFY(controller.isPlaying());
    QCOMPARE(controller.percentComplete(), 0.5);
    QCOMPARE(controller.property("playheadTime").toString(), QStringLiteral("01m:30s"));

    controller.setLink(nullptr);
}

void LogReplayLinkControllerTest::_testResetWhenLinkDisconnects()
{
    SharedLinkConfigurationPtr config = std::make_shared<LogReplayConfiguration>(QStringLiteral("LogReplayLinkControllerTest"));
    LogReplayLink link(config);
    LogReplayLinkController controller;

    controller.setLink(&link);

    emit link.logFileStats(3661);
    emit link.playbackStarted();
    emit link.playbackPercentCompleteChanged(0.5);
    emit link.currentLogTimeSecs(90);

    // Link disconnect must reset all controller state (issue #13251 bug 1)
    emit link.disconnected();

    QCOMPARE(controller.link(), nullptr);
    QVERIFY(!controller.isPlaying());
    QCOMPARE(controller.percentComplete(), 0.0);
    QVERIFY(controller.property("totalTime").toString().isEmpty());
    QVERIFY(controller.property("playheadTime").toString().isEmpty());

    // Re-attach: a new session starting at t=0 must update the playhead label even
    // though the detach reset cleared it (0 must not be treated as "no change").
    controller.setLink(&link);
    emit link.currentLogTimeSecs(0);
    QCOMPARE(controller.property("playheadTime").toString(), QStringLiteral("00m:00s"));

    // Replaying the same log time as before the detach must also update the label
    // (stale _playheadSecs guard).
    emit link.currentLogTimeSecs(90);
    QCOMPARE(controller.property("playheadTime").toString(), QStringLiteral("01m:30s"));

    controller.setLink(nullptr);
}

void LogReplayLinkControllerTest::_testDetachedLinkSignalsIgnored()
{
    SharedLinkConfigurationPtr config = std::make_shared<LogReplayConfiguration>(QStringLiteral("LogReplayLinkControllerTest"));
    LogReplayLink link(config);
    LogReplayLinkController controller;

    controller.setLink(&link);
    controller.setLink(nullptr);

    // A detached link's signals must no longer affect the controller (regression:
    // setLink previously only disconnected controller -> link, leaving the
    // link -> controller connections live).
    emit link.logFileStats(3661);
    emit link.playbackStarted();
    emit link.playbackPercentCompleteChanged(0.5);
    emit link.currentLogTimeSecs(90);

    QCOMPARE(controller.link(), nullptr);
    QVERIFY(!controller.isPlaying());
    QCOMPARE(controller.percentComplete(), 0.0);
    QVERIFY(controller.property("totalTime").toString().isEmpty());
    QVERIFY(controller.property("playheadTime").toString().isEmpty());
}

void LogReplayLinkControllerTest::_testLogTimes()
{
    SharedLinkConfigurationPtr config = std::make_shared<LogReplayConfiguration>(QStringLiteral("LogReplayLinkControllerTest"));
    LogReplayLink link(config);
    LogReplayLinkController controller;
    controller.setLink(&link);

    emit link.logTimeRange(1765500000000000ULL, 1765500600000000ULL);
    QCOMPARE(controller.logStartMSecs(), 1765500000000LL);
    QCOMPARE(controller.logEndMSecs(), 1765500600000LL);
    QCOMPARE(controller.logTimeMSecs(), 1765500000000LL);

    emit link.logTimeUSecs(1765500012345678ULL);
    QCOMPARE(controller.logTimeMSecs(), 1765500012345LL);

    controller.setLink(nullptr);
    QCOMPARE(controller.logStartMSecs(), 0LL);
    QCOMPARE(controller.logTimeMSecs(), 0LL);
}

void LogReplayLinkControllerTest::_testVideoStartFromName()
{
    const QDateTime expected(QDate(2026, 12, 12), QTime(9, 30, 15));
    QCOMPARE(LogReplayLinkController::videoStartMSecs(QStringLiteral("C:/Video/2026-12-12_09.30.15.mkv")),
             expected.toMSecsSinceEpoch());
    // A second recording of the same second, and a tagged stream
    QCOMPARE(LogReplayLinkController::videoStartMSecs(QStringLiteral("/v/2026-12-12_09.30.15_2.mp4")),
             expected.toMSecsSinceEpoch());
    QCOMPARE(LogReplayLinkController::videoStartMSecs(QStringLiteral("/nowhere/holiday.mp4")), 0LL);
}

void LogReplayLinkControllerTest::_testFindVideo()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    for (const QString &name : {QStringLiteral("2026-12-12_08.00.00.mkv"), QStringLiteral("2026-12-12_09.29.50.mkv"),
                                QStringLiteral("2026-12-12_09.40.00.mp4"), QStringLiteral("2026-12-12_09.30.00.ass")}) {
        QFile file(directory.filePath(name));
        QVERIFY(file.open(QIODevice::WriteOnly));
    }

    const qint64 logStart = QDateTime(QDate(2026, 12, 12), QTime(9, 30, 0)).toMSecsSinceEpoch();
    const qint64 logEnd = logStart + 20 * 60 * 1000;
    QCOMPARE(LogReplayLinkController::findVideo(directory.path(), logStart, logEnd),
             directory.filePath(QStringLiteral("2026-12-12_09.29.50.mkv")));

    // Nothing recorded near a log of another day
    const qint64 otherDay = logStart + 24LL * 60 * 60 * 1000;
    QVERIFY(LogReplayLinkController::findVideo(directory.path(), otherDay, otherDay + 60000).isEmpty());
    QVERIFY(LogReplayLinkController::findVideo(QString(), logStart, logEnd).isEmpty());
}

UT_REGISTER_TEST(LogReplayLinkControllerTest, TestLabel::Unit, TestLabel::Comms)
