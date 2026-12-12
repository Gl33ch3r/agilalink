#include "UVCDevicesTest.h"

#include <algorithm>

#include <QtMultimedia/QCameraDevice>
#include <QtMultimedia/QVideoFrame>
#include <QtMultimedia/private/qcameradevice_p.h>

#include "UVCDevices.h"

namespace {

QCameraFormat cameraFormat(QSize resolution, float maxFrameRate, QVideoFrameFormat::PixelFormat pixelFormat)
{
    auto* const format = new QCameraFormatPrivate;
    format->resolution = resolution;
    format->minFrameRate = maxFrameRate;
    format->maxFrameRate = maxFrameRate;
    format->pixelFormat = pixelFormat;
    return format->create();
}

/// A camera offering, in a driver's arbitrary order, one format twice.
QCameraDevice camera()
{
    auto* const device = new QCameraDevicePrivate;
    device->id = QByteArrayLiteral("/dev/video0");
    device->description = QStringLiteral("Test Camera");
    device->videoFormats = {
        cameraFormat(QSize(640, 480), 30.0F, QVideoFrameFormat::Format_YUYV),
        cameraFormat(QSize(1920, 1080), 30.0F, QVideoFrameFormat::Format_Jpeg),
        cameraFormat(QSize(1920, 1080), 60.0F, QVideoFrameFormat::Format_Jpeg),
        cameraFormat(QSize(1280, 720), 7.5F, QVideoFrameFormat::Format_NV12),
        cameraFormat(QSize(640, 480), 30.0F, QVideoFrameFormat::Format_YUYV),
    };
    return device->create();
}

}  // namespace

void UVCDevicesTest::_testPixelFormatName()
{
    QCOMPARE(UVCDevices::pixelFormatName(QVideoFrameFormat::Format_Jpeg), QStringLiteral("MJPEG"));
    QCOMPARE(UVCDevices::pixelFormatName(QVideoFrameFormat::Format_YUYV), QStringLiteral("YUYV"));
    QCOMPARE(UVCDevices::pixelFormatName(QVideoFrameFormat::Format_NV12), QStringLiteral("NV12"));
    QVERIFY(UVCDevices::pixelFormatName(QVideoFrameFormat::Format_Invalid).isEmpty());
}

void UVCDevicesTest::_testFormatNamesBestFirst()
{
    // More pixels first, then the higher frame rate; a format offered twice is listed once.
    QCOMPARE(UVCDevices::formatNames(camera()), QStringList({
                                                    QStringLiteral("1920x1080 60 fps MJPEG"),
                                                    QStringLiteral("1920x1080 30 fps MJPEG"),
                                                    QStringLiteral("1280x720 7.5 fps NV12"),
                                                    QStringLiteral("640x480 30 fps YUYV"),
                                                }));
    QVERIFY(UVCDevices::formatNames(QCameraDevice()).isEmpty());
}

void UVCDevicesTest::_testFormatByName()
{
    const QCameraFormat format = UVCDevices::format(camera(), QStringLiteral("1280x720 7.5 fps NV12"));
    QVERIFY(!format.isNull());
    QCOMPARE(format.resolution(), QSize(1280, 720));
    QCOMPARE(format.maxFrameRate(), 7.5F);
    QCOMPARE(format.pixelFormat(), QVideoFrameFormat::Format_NV12);

    // Auto, and formats the camera doesn't offer, are no format: Qt chooses.
    QVERIFY(UVCDevices::format(camera(), QString()).isNull());
    QVERIFY(UVCDevices::format(camera(), QStringLiteral("3840x2160 30 fps MJPEG")).isNull());
}

void UVCDevicesTest::_testUniformFrames()
{
    // The screens a capture card sends without an input signal: black, or one colour.
    QImage black(1920, 1080, QImage::Format_RGB32);
    black.fill(Qt::black);
    QVERIFY(UVCDevices::isUniform(black));
    QImage blue(640, 480, QImage::Format_RGB32);
    blue.fill(QColor(0, 0, 200));
    QVERIFY(UVCDevices::isUniform(blue));

    // Sensor noise of a level or two is still flat.
    QImage noisy = blue;
    for (int y = 0; y < noisy.height(); y += 7) {
        for (int x = 0; x < noisy.width(); x += 5) {
            noisy.setPixelColor(x, y, QColor(0, 1, 201));
        }
    }
    QVERIFY(UVCDevices::isUniform(noisy));

    // Any picture varies.
    QImage picture(640, 480, QImage::Format_RGB32);
    for (int y = 0; y < picture.height(); ++y) {
        for (int x = 0; x < picture.width(); ++x) {
            picture.setPixelColor(x, y, QColor(x % 256, y % 256, 90));
        }
    }
    QVERIFY(!UVCDevices::isUniform(picture));
    QVERIFY(!UVCDevices::isUniform(QImage()));
}

void UVCDevicesTest::_testNoSignalScreen()
{
    // A card's screen without an input: flat, dark and unchanging
    QImage black(1280, 720, QImage::Format_RGB32);
    black.fill(Qt::black);
    const QByteArray blackGrid = UVCDevices::brightnessGrid(black);
    QCOMPARE(blackGrid.size(), 32 * 18);
    QVERIFY(UVCDevices::isNoSignalScreen(blackGrid, blackGrid));
    QImage blue(640, 480, QImage::Format_RGB32);
    blue.fill(QColor(0, 0, 200));
    const QByteArray blueGrid = UVCDevices::brightnessGrid(blue);
    QVERIFY(UVCDevices::isNoSignalScreen(blueGrid, blueGrid));

    // Nothing to compare with yet
    QVERIFY(!UVCDevices::isNoSignalScreen(blackGrid, QByteArray()));

    // A camera pointed at a clear sky is flat but bright
    QImage sky(640, 480, QImage::Format_RGB32);
    sky.fill(QColor(150, 190, 235));
    const QByteArray skyGrid = UVCDevices::brightnessGrid(sky);
    QVERIFY(UVCDevices::isUniform(skyGrid));
    QVERIFY(!UVCDevices::isNoSignalScreen(skyGrid, skyGrid));

    // At night it is dark and flat, but its sensor noise changes from one frame to the next
    QImage night(640, 480, QImage::Format_RGB32);
    night.fill(QColor(12, 12, 12));
    QImage nextNight(640, 480, QImage::Format_RGB32);
    nextNight.fill(QColor(12, 12, 12));
    for (int y = 0; y < nextNight.height(); ++y) {
        for (int x = 0; x < nextNight.width(); ++x) {
            if (((x / 20) + (y / 26)) % 2 == 0) {
                nextNight.setPixelColor(x, y, QColor(16, 16, 16));
            }
        }
    }
    QVERIFY(!UVCDevices::isNoSignalScreen(UVCDevices::brightnessGrid(nextNight), UVCDevices::brightnessGrid(night)));
}

void UVCDevicesTest::_testFrameBrightnessGrid()
{
    // Read straight from the brightness plane of a YUV frame
    QVideoFrame frame(QVideoFrameFormat(QSize(64, 36), QVideoFrameFormat::Format_NV12));
    QVERIFY(frame.map(QVideoFrame::WriteOnly));
    for (int y = 0; y < 36; ++y) {
        std::fill_n(frame.bits(0) + (y * frame.bytesPerLine(0)), 64, static_cast<uchar>(y < 18 ? 20 : 200));
    }
    frame.unmap();
    const QByteArray grid = UVCDevices::brightnessGrid(frame);
    QCOMPARE(grid.size(), 32 * 18);
    QCOMPARE(static_cast<uchar>(grid.at(0)), uchar(20));
    QCOMPARE(static_cast<uchar>(grid.at(grid.size() - 1)), uchar(200));
    QVERIFY(!UVCDevices::isUniform(grid));
}

UT_REGISTER_TEST(UVCDevicesTest, TestLabel::Unit)
