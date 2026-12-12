#include "UVCDevices.h"

#include <algorithm>
#include <cmath>
#include <utility>

#include <QtCore/QCoreApplication>
#include <QtCore/QPermissions>
#include <QtMultimedia/QMediaDevices>

#include "AppMessages.h"

QStringList UVCDevices::deviceNames()
{
    QStringList names;
    for (const QCameraDevice& camera : QMediaDevices::videoInputs()) {
        names.append(camera.description());
    }
    return names;
}

QCameraDevice UVCDevices::device(const QString& description)
{
    if (description.isEmpty()) {
        return QCameraDevice();
    }
    const QList<QCameraDevice> cameras = QMediaDevices::videoInputs();
    const auto camera = std::find_if(cameras.cbegin(), cameras.cend(), [&description](const QCameraDevice& candidate) {
        return candidate.description() == description;
    });
    return (camera != cameras.cend()) ? *camera : QCameraDevice();
}

bool UVCDevices::deviceExists(const QString& description)
{
    return !device(description).isNull();
}

namespace {

// A coarse grid is enough: a picture with any content varies between its cells.
constexpr int kGridColumns = 32;
constexpr int kGridRows = 18;

double gridMean(const QByteArray& grid)
{
    double sum = 0.0;
    for (const char value : grid) {
        sum += static_cast<uchar>(value);
    }
    return sum / grid.size();
}

}  // namespace

QByteArray UVCDevices::brightnessGrid(const QImage& image)
{
    if (image.isNull()) {
        return QByteArray();
    }
    const QImage grid = image.scaled(kGridColumns, kGridRows, Qt::IgnoreAspectRatio, Qt::FastTransformation)
                            .convertToFormat(QImage::Format_Grayscale8);
    QByteArray values;
    values.reserve(kGridColumns * kGridRows);
    for (int y = 0; y < grid.height(); ++y) {
        values.append(reinterpret_cast<const char*>(grid.constScanLine(y)), grid.width());
    }
    return values;
}

QByteArray UVCDevices::brightnessGrid(const QVideoFrame& frame)
{
    // Where each pixel's brightness byte sits in the first plane: its offset in a pixel group and the group's size
    int lumaOffset = 0;
    int bytesPerPixel = 1;
    switch (frame.pixelFormat()) {
        case QVideoFrameFormat::Format_NV12:
        case QVideoFrameFormat::Format_NV21:
        case QVideoFrameFormat::Format_YUV420P:
        case QVideoFrameFormat::Format_YUV422P:
        case QVideoFrameFormat::Format_YV12:
        case QVideoFrameFormat::Format_IMC1:
        case QVideoFrameFormat::Format_IMC2:
        case QVideoFrameFormat::Format_IMC3:
        case QVideoFrameFormat::Format_IMC4:
        case QVideoFrameFormat::Format_Y8:
            break;
        case QVideoFrameFormat::Format_YUYV:
            bytesPerPixel = 2;
            break;
        case QVideoFrameFormat::Format_UYVY:
            lumaOffset = 1;
            bytesPerPixel = 2;
            break;
        case QVideoFrameFormat::Format_P010:
        case QVideoFrameFormat::Format_P016:
        case QVideoFrameFormat::Format_YUV420P10:
        case QVideoFrameFormat::Format_Y16:
            // Little-endian 16 bit samples: the high byte is the brightness
            lumaOffset = 1;
            bytesPerPixel = 2;
            break;
        default:
            return brightnessGrid(frame.toImage());
    }

    QVideoFrame mapped = frame;
    if (!mapped.map(QVideoFrame::ReadOnly)) {
        return QByteArray();
    }
    const int width = mapped.width();
    const int height = mapped.height();
    const int stride = mapped.bytesPerLine(0);
    const uchar* const bits = mapped.bits(0);
    QByteArray values;
    if (bits && (width > 0) && (height > 0)) {
        values.reserve(kGridColumns * kGridRows);
        for (int row = 0; row < kGridRows; ++row) {
            const int y = ((2 * row + 1) * height) / (2 * kGridRows);
            for (int column = 0; column < kGridColumns; ++column) {
                const int x = ((2 * column + 1) * width) / (2 * kGridColumns);
                values.append(static_cast<char>(bits[(qsizetype(y) * stride) + (x * bytesPerPixel) + lumaOffset]));
            }
        }
    }
    mapped.unmap();
    return values;
}

bool UVCDevices::isUniform(const QByteArray& grid)
{
    if (grid.isEmpty()) {
        return false;
    }
    constexpr double kMaxDeviation = 3.0;
    const double mean = gridMean(grid);
    double sumOfSquares = 0.0;
    for (const char value : grid) {
        const double difference = static_cast<uchar>(value) - mean;
        sumOfSquares += difference * difference;
    }
    return std::sqrt(sumOfSquares / grid.size()) < kMaxDeviation;
}

bool UVCDevices::isUniform(const QImage& image)
{
    return isUniform(brightnessGrid(image));
}

bool UVCDevices::isNoSignalScreen(const QByteArray& grid, const QByteArray& previousGrid)
{
    // Black, or the blue some cards show, is dark: a clear sky or a white wall is not. Pure blue converted to grey
    // is about 58.
    constexpr double kMaxMean = 72.0;
    constexpr int kMaxChange = 1;
    if (!isUniform(grid) || (gridMean(grid) >= kMaxMean) || (previousGrid.size() != grid.size())) {
        return false;
    }
    for (qsizetype i = 0; i < grid.size(); ++i) {
        if (std::abs(static_cast<uchar>(grid.at(i)) - static_cast<uchar>(previousGrid.at(i))) > kMaxChange) {
            return false;
        }
    }
    return true;
}

QString UVCDevices::pixelFormatName(QVideoFrameFormat::PixelFormat pixelFormat)
{
    switch (pixelFormat) {
        case QVideoFrameFormat::Format_Invalid:
            return QString();
        case QVideoFrameFormat::Format_Jpeg:
            // A camera's JPEG frames are motion JPEG.
            return QStringLiteral("MJPEG");
        default:
            return QVideoFrameFormat::pixelFormatToString(pixelFormat);
    }
}

QString UVCDevices::formatName(const QCameraFormat& format)
{
    const QSize resolution = format.resolution();
    return QStringLiteral("%1x%2 %3 fps %4")
        .arg(resolution.width())
        .arg(resolution.height())
        .arg(QString::number(format.maxFrameRate(), 'g', 4), pixelFormatName(format.pixelFormat()));
}

QStringList UVCDevices::formatNames(const QCameraDevice& device)
{
    QList<QCameraFormat> formats = device.videoFormats();
    std::stable_sort(formats.begin(), formats.end(), [](const QCameraFormat& a, const QCameraFormat& b) {
        const qint64 pixelsA = qint64(a.resolution().width()) * a.resolution().height();
        const qint64 pixelsB = qint64(b.resolution().width()) * b.resolution().height();
        return (pixelsA != pixelsB) ? (pixelsA > pixelsB) : (a.maxFrameRate() > b.maxFrameRate());
    });
    QStringList names;
    for (const QCameraFormat& format : std::as_const(formats)) {
        const QString name = formatName(format);
        if (!names.contains(name)) {
            names.append(name);
        }
    }
    return names;
}

QCameraFormat UVCDevices::format(const QCameraDevice& device, const QString& name)
{
    if (name.isEmpty()) {
        return QCameraFormat();
    }
    const QList<QCameraFormat> formats = device.videoFormats();
    const auto format = std::find_if(formats.cbegin(), formats.cend(),
                                     [&name](const QCameraFormat& candidate) { return formatName(candidate) == name; });
    return (format != formats.cend()) ? *format : QCameraFormat();
}

void UVCDevices::requestPermission(QObject* context, std::function<void()> granted)
{
    const QCameraPermission cameraPermission;
    if (qApp->checkPermission(cameraPermission) != Qt::PermissionStatus::Undetermined) {
        return;
    }
    qApp->requestPermission(cameraPermission, context, [granted = std::move(granted)](const QPermission& permission) {
        if (permission.status() != Qt::PermissionStatus::Granted) {
            QGC::showAppMessage(QCoreApplication::translate("UVCDevices", "Failed to get camera permission"));
            return;
        }
        if (granted) {
            granted();
        }
    });
}
