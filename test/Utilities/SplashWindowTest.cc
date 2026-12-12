#include "SplashWindowTest.h"

#include <QtCore/QPointer>
#include <QtTest/QSignalSpy>

#include "SplashWindow.h"

void SplashWindowTest::_testPaint()
{
    SplashWindow splash;
    splash.setStatus(QStringLiteral("Loading video…"));
    QCOMPARE(splash.status(), QStringLiteral("Loading video…"));

    const QImage image = splash.grab();
    QCOMPARE(image.size() / image.devicePixelRatio(), QSize(SplashWindow::kWidth, SplashWindow::kHeight));

    // Transparent outside the rounded corners, opaque inside the card
    QCOMPARE(qAlpha(image.pixel(0, 0)), 0);
    const QPoint inside = QPoint(SplashWindow::kWidth / 2, SplashWindow::kHeight - 4) * image.devicePixelRatio();
    QCOMPARE(qAlpha(image.pixel(inside)), 255);
}

void SplashWindowTest::_testFinishWithoutMainWindow()
{
    QPointer<SplashWindow> splash = new SplashWindow();
    splash->showSplash();
    QSignalSpy finishedSpy(splash.data(), &SplashWindow::finished);
    QVERIFY(finishedSpy.isValid());

    splash->finish(nullptr);
    QTRY_COMPARE_WITH_TIMEOUT(finishedSpy.count(), 1, 2000);
    QTRY_VERIFY_WITH_TIMEOUT(splash.isNull(), 2000);
}

UT_REGISTER_TEST(SplashWindowTest, TestLabel::Unit, TestLabel::Utilities)
