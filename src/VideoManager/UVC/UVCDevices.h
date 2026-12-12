#pragma once

#include <functional>

#include <QtCore/QByteArray>
#include <QtCore/QString>
#include <QtCore/qcontainerfwd.h>
#include <QtGui/QImage>
#include <QtMultimedia/QCameraDevice>
#include <QtMultimedia/QVideoFrame>
#include <QtMultimedia/QVideoFrameFormat>

class QObject;

/// USB (UVC) cameras offered as video sources. A camera's description is its video source name. UVCCameraController,
/// the VideoReceiver of a camera, runs the selected one through Qt Multimedia.
namespace UVCDevices {

/// Descriptions of the attached cameras.
QStringList deviceNames();
/// The attached camera of description @p description; a null device when none is.
QCameraDevice device(const QString& description);
bool deviceExists(const QString& description);

/// "MJPEG", "YUYV", "NV12", ...; empty for an invalid format.
QString pixelFormatName(QVideoFrameFormat::PixelFormat pixelFormat);
/// "1920x1080 30 fps MJPEG": a camera format as settings store it and menus show it.
QString formatName(const QCameraFormat& format);
/// The formats @p device offers, as formatName() strings without duplicates, best first: more pixels, then a higher
/// frame rate.
QStringList formatNames(const QCameraDevice& device);
/// The format of @p device that formatName() calls @p name; a null format for none.
QCameraFormat format(const QCameraDevice& device, const QString& name);
/// The brightness of @p image sampled over a coarse grid, one byte a cell; empty for a null image.
QByteArray brightnessGrid(const QImage& image);
/// The brightness of @p frame over the same grid. It is read straight from the frame's brightness plane where the
/// frame has one, which costs far less than converting the whole frame; empty when the frame cannot be read.
QByteArray brightnessGrid(const QVideoFrame& frame);
/// Whether @p grid is one flat colour: the spread of its brightness is below a few levels. An empty grid is not.
bool isUniform(const QByteArray& grid);
/// Whether @p image is one flat colour, as the black, blue or logo-free screen a capture card sends when its input
/// has no signal. A null image is not.
bool isUniform(const QImage& image);
/// Whether @p grid looks like the screen a capture card sends without an input signal: flat, dark (black or blue)
/// and the same as @p previousGrid, sampled a moment before. A camera's own picture is never quite unchanging, even
/// of a clear sky or at night: its sensor noise varies from frame to frame.
bool isNoSignalScreen(const QByteArray& grid, const QByteArray& previousGrid);
/// Asks for camera permission unless the user already answered. @p granted is then called, on @p context's thread,
/// if the user grants it; the user is told when it is refused.
void requestPermission(QObject* context, std::function<void()> granted);

}  // namespace UVCDevices
