#include "SplashWindow.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QPropertyAnimation>
#include <QtGui/QBackingStore>
#include <QtGui/QFontMetricsF>
#include <QtGui/QGuiApplication>
#include <QtGui/QPainter>
#include <QtGui/QPainterPath>
#include <QtGui/QScreen>
#include <QtQuick/QQuickWindow>
#include <QtSvg/QSvgRenderer>

#include "QGCLoggingCategory.h"

QGC_LOGGING_CATEGORY(SplashWindowLog, "Utilities.SplashWindow")

namespace {

// The orbit ring and the bird of the AgilaLink mark (resources/QGCLogoFull.svg), apart so the ring can turn
constexpr char kGradient[] =
    R"svg(<defs><linearGradient id="mk" gradientUnits="userSpaceOnUse" x1="6" y1="6" x2="94" y2="94">)svg"
    R"svg(<stop offset="0" stop-color="#8b74ff"/><stop offset="1" stop-color="#22d3ee"/></linearGradient></defs>)svg";
constexpr char kRing[] =
    R"svg(<circle cx="50" cy="50" r="44" fill="none" stroke="url(#mk)" stroke-width="3.2" stroke-linecap="round" )svg"
    R"svg(stroke-dasharray="230 47" transform="rotate(-20 50 50)"/>)svg"
    R"svg(<circle cx="88" cy="22" r="4.2" fill="#22d3ee"/>)svg";
constexpr char kBird[] =
    R"svg(<g fill="url(#mk)">)svg"
    R"svg(<path d="M50 47 C42 39 28 33 7 35 L17 41 L7 45 L21 48 L11 54 L25 55 L17 61 C31 59 42 57 50 63 Z"/>)svg"
    R"svg(<path d="M50 47 C58 39 72 33 93 35 L83 41 L93 45 L79 48 L89 54 L75 55 L83 61 C69 59 58 57 50 63 Z"/>)svg"
    R"svg(<circle cx="50" cy="38" r="7.5"/><path d="M44 46 Q50 42 56 46 L58 64 L50 79 L42 64 Z"/></g>)svg";

QByteArray svgDocument(const char *body)
{
    return QByteArray(R"svg(<svg xmlns="http://www.w3.org/2000/svg" viewBox="2 2 96 96">)svg") + kGradient + body +
           "</svg>";
}

constexpr int kRadius = 22;
constexpr int kMarkSize = 80;
constexpr int kSpinPeriodMs = 2400;
constexpr int kFadeMs = 220;
// A start-up that never draws a frame (a failed QML load) must not leave the splash up
constexpr int kCloseTimeoutMs = 30000;

const QColor kSurface(0x0f, 0x11, 0x16);
const QColor kText(0xee, 0xf0, 0xf6);
const QColor kMuted(0x8a, 0x90, 0xa2);
const QColor kDim(0x5b, 0x61, 0x72);

}  // namespace

SplashWindow::SplashWindow(QWindow *parent)
    : QWindow(parent)
    , _backingStore(new QBackingStore(this))
{
    setFlags(Qt::SplashScreen | Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint);
    setTitle(QCoreApplication::applicationName());

    // Transparent outside the rounded corners
    QSurfaceFormat surfaceFormat = format();
    surfaceFormat.setAlphaBufferSize(8);
    setFormat(surfaceFormat);

    resize(kWidth, kHeight);

    _spinTimer.setInterval(16);
    (void) connect(&_spinTimer, &QTimer::timeout, this, &SplashWindow::_renderNow);

    _closeTimeout.setSingleShot(true);
    _closeTimeout.setInterval(kCloseTimeoutMs);
    (void) connect(&_closeTimeout, &QTimer::timeout, this, &SplashWindow::_fadeOut);
}

SplashWindow::~SplashWindow() = default;

void SplashWindow::showSplash()
{
    if (const QScreen *const primary = QGuiApplication::primaryScreen()) {
        const QRect area = primary->availableGeometry();
        setPosition(area.center() - QPoint(kWidth / 2, kHeight / 2));
    }

    show();
    _spinClock.start();
    _spinTimer.start();
    _closeTimeout.start();

    // Start-up keeps the event loop busy from here on, so wait for the window to be shown and paint it now
    QElapsedTimer shown;
    shown.start();
    while (!isExposed() && (shown.elapsed() < 500)) {
        QCoreApplication::processEvents(QEventLoop::ExcludeUserInputEvents, 20);
    }
    _renderNow();
}

void SplashWindow::setStatus(const QString &status)
{
    qCDebug(SplashWindowLog) << "Status:" << status;
    _status = status;
    _renderNow();
}

void SplashWindow::finish(QQuickWindow *mainWindow)
{
    if (!mainWindow) {
        _fadeOut();
        return;
    }
    // Emitted on the render thread
    (void) connect(mainWindow, &QQuickWindow::frameSwapped, this, &SplashWindow::_fadeOut,
                   static_cast<Qt::ConnectionType>(Qt::QueuedConnection | Qt::SingleShotConnection));
}

QImage SplashWindow::grab()
{
    QImage image(QSize(kWidth, kHeight) * devicePixelRatio(), QImage::Format_ARGB32_Premultiplied);
    image.setDevicePixelRatio(devicePixelRatio());
    image.fill(Qt::transparent);
    QPainter painter(&image);
    _paint(painter);
    return image;
}

void SplashWindow::exposeEvent(QExposeEvent *event)
{
    Q_UNUSED(event);
    _renderNow();
}

void SplashWindow::resizeEvent(QResizeEvent *event)
{
    Q_UNUSED(event);
    _backingStore->resize(size());
}

void SplashWindow::_renderNow()
{
    if (!isExposed()) {
        return;
    }

    const QRect area(QPoint(0, 0), size());
    _backingStore->beginPaint(area);
    {
        QPainter painter(_backingStore->paintDevice());
        painter.setCompositionMode(QPainter::CompositionMode_Source);
        painter.fillRect(area, Qt::transparent);
        painter.setCompositionMode(QPainter::CompositionMode_SourceOver);
        _paint(painter);
    }
    _backingStore->endPaint();
    _backingStore->flush(area);
}

void SplashWindow::_paint(QPainter &painter)
{
    painter.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform | QPainter::TextAntialiasing);

    const QRectF card(0.5, 0.5, kWidth - 1, kHeight - 1);
    QPainterPath shape;
    shape.addRoundedRect(card, kRadius, kRadius);

    painter.fillPath(shape, kSurface);
    QRadialGradient glow(QPointF(kWidth / 2.0, kHeight * 0.35), kWidth * 0.42);
    glow.setColorAt(0, QColor(79, 124, 255, 64));
    glow.setColorAt(1, QColor(79, 124, 255, 0));
    painter.fillPath(shape, glow);
    painter.setPen(QPen(QColor(255, 255, 255, 30), 1));
    painter.drawPath(shape);

    const qreal dpr = painter.device()->devicePixelRatioF();
    if (_imageDpr != dpr) {
        _ring = _svgImage(svgDocument(kRing), kMarkSize, dpr);
        _mark = _svgImage(svgDocument(kBird), kMarkSize, dpr);
        _imageDpr = dpr;
    }

    const QPointF markCentre(kWidth / 2.0, 44 + (kMarkSize / 2.0));
    const QRectF markRect(markCentre - QPointF(kMarkSize / 2.0, kMarkSize / 2.0), QSizeF(kMarkSize, kMarkSize));
    painter.save();
    painter.translate(markCentre);
    painter.rotate(_spinClock.isValid() ? (360.0 * (_spinClock.elapsed() % kSpinPeriodMs) / kSpinPeriodMs) : 0);
    painter.translate(-markCentre);
    painter.drawImage(markRect, _ring);
    painter.restore();
    painter.drawImage(markRect, _mark);

    // Wordmark: "Agila" in the text colour, "Link" in the brand gradient
    QFont word(QStringLiteral("Inter"));
    word.setPixelSize(30);
    word.setWeight(QFont::Bold);
    word.setLetterSpacing(QFont::AbsoluteSpacing, -0.6);
    painter.setFont(word);
    const QFontMetricsF wordMetrics(word);
    const QString agila = QStringLiteral("Agila");
    const QString link = QStringLiteral("Link");
    const qreal agilaWidth = wordMetrics.horizontalAdvance(agila);
    const qreal wordLeft = (kWidth - agilaWidth - wordMetrics.horizontalAdvance(link)) / 2.0;
    const qreal wordBaseline = markRect.bottom() + 20 + wordMetrics.ascent();
    painter.setPen(kText);
    painter.drawText(QPointF(wordLeft, wordBaseline), agila);
    QLinearGradient linkGradient(QPointF(wordLeft + agilaWidth, 0), QPointF(kWidth - wordLeft, 0));
    linkGradient.setColorAt(0, QColor(0x7c, 0x5c, 0xff));
    linkGradient.setColorAt(0.5, QColor(0x4f, 0x7c, 0xff));
    linkGradient.setColorAt(1, QColor(0x22, 0xd3, 0xee));
    painter.setPen(QPen(QBrush(linkGradient), 1));
    painter.drawText(QPointF(wordLeft + agilaWidth, wordBaseline), link);

    QFont statusFont(QStringLiteral("Inter"));
    statusFont.setPixelSize(15);
    painter.setFont(statusFont);
    painter.setPen(kMuted);
    painter.drawText(QRectF(20, wordBaseline + 14, kWidth - 40, 24), Qt::AlignHCenter | Qt::AlignTop, _status);

    QFont footFont(QStringLiteral("JetBrains Mono"));
    footFont.setPixelSize(12);
    painter.setFont(footFont);
    painter.setPen(kDim);
    const QRectF foot(22, kHeight - 38, kWidth - 44, 20);
    painter.drawText(foot, Qt::AlignLeft | Qt::AlignVCenter, QCoreApplication::applicationVersion());
    painter.drawText(foot, Qt::AlignRight | Qt::AlignVCenter, tr("Ground control"));
}

void SplashWindow::_fadeOut()
{
    if (_finishing) {
        return;
    }
    _finishing = true;
    _closeTimeout.stop();
    qCDebug(SplashWindowLog) << "Closing";

    // Windows drawn without a display (tests) can't change their opacity
    const QString platform = QGuiApplication::platformName();
    if ((platform == QLatin1String("offscreen")) || (platform == QLatin1String("minimal"))) {
        _close();
        return;
    }

    QPropertyAnimation *const fade = new QPropertyAnimation(this, "opacity", this);
    fade->setDuration(kFadeMs);
    fade->setStartValue(1.0);
    fade->setEndValue(0.0);
    (void) connect(fade, &QPropertyAnimation::finished, this, &SplashWindow::_close);
    fade->start(QAbstractAnimation::DeleteWhenStopped);
}

void SplashWindow::_close()
{
    _spinTimer.stop();
    close();
    emit finished();
    deleteLater();
}

QImage SplashWindow::_svgImage(const QByteArray &svg, int size, qreal dpr) const
{
    QImage image(QSize(size, size) * dpr, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);
    QSvgRenderer renderer(svg);
    QPainter painter(&image);
    renderer.render(&painter);
    painter.end();
    image.setDevicePixelRatio(dpr);
    return image;
}
