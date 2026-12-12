#pragma once

#include <QtCore/QElapsedTimer>
#include <QtCore/QLoggingCategory>
#include <QtCore/QTimer>
#include <QtGui/QImage>
#include <QtGui/QWindow>

class QBackingStore;
class QQuickWindow;

Q_DECLARE_LOGGING_CATEGORY(SplashWindowLog)

/// The start-up splash: the AgilaLink mark with its orbit ring turning, the wordmark, the current start-up stage and
/// the version. Painted directly rather than in QML, so it shows before the QML engine exists. It closes, fading out,
/// once the main window has drawn its first frame.
class SplashWindow : public QWindow
{
    Q_OBJECT

public:
    static constexpr int kWidth = 500;
    static constexpr int kHeight = 296;

    explicit SplashWindow(QWindow *parent = nullptr);
    ~SplashWindow() override;

    /// Shows the splash centred on the primary screen and paints it before returning.
    void showSplash();

    /// The start-up stage shown under the wordmark. Painted at once, since start-up blocks the event loop.
    void setStatus(const QString &status);
    QString status() const { return _status; }

    /// Fades the splash out and deletes it once @p mainWindow has drawn its first frame, or at once without one.
    void finish(QQuickWindow *mainWindow);

    /// The splash as it would be painted now, for tests.
    QImage grab();

signals:
    void finished();

protected:
    void exposeEvent(QExposeEvent *event) override;
    void resizeEvent(QResizeEvent *event) override;

private:
    void _renderNow();
    void _paint(QPainter &painter);
    void _fadeOut();
    void _close();
    QImage _svgImage(const QByteArray &svg, int size, qreal dpr) const;

    QBackingStore *_backingStore = nullptr;
    QTimer _spinTimer;
    QTimer _closeTimeout;
    QElapsedTimer _spinClock;
    QString _status;
    QImage _ring;
    QImage _mark;
    qreal _imageDpr = 0;
    bool _finishing = false;
};
