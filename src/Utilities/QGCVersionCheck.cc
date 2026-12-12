#include "QGCVersionCheck.h"

#include <optional>

#include <QtCore/QApplicationStatic>
#include <QtCore/QCoreApplication>
#include <QtCore/QFile>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QRegularExpression>
#include <QtCore/QVersionNumber>

#include "AppSettings.h"
#include "Fact.h"
#include "QGCApplication.h"
#include "QGCCorePlugin.h"
#include "QGCFileDownload.h"
#include "QGCLoggingCategory.h"
#include "SettingsManager.h"

QGC_LOGGING_CATEGORY(QGCVersionCheckLog, "Utilities.QGCVersionCheck")

Q_APPLICATION_STATIC(QGCVersionCheck, _qgcVersionCheckInstance);

namespace {

std::optional<QVersionNumber> _parseVersion(const QString& versionString)
{
    static const QRegularExpression regExp(QStringLiteral("^v(\\d+)\\.(\\d+)\\.(\\d+)"));
    const QRegularExpressionMatch match = regExp.match(versionString.trimmed());
    if (!match.hasMatch()) {
        return std::nullopt;
    }

    return QVersionNumber(match.captured(1).toInt(), match.captured(2).toInt(), match.captured(3).toInt());
}

/// A development or test build made before its version was released, such as v5.2.0-dev-12-gabc or v5.2.0-rc.1
bool _isPrerelease(const QString& versionString)
{
    static const QRegularExpression regExp(QStringLiteral("^v\\d+\\.\\d+\\.\\d+-(dev|alpha|beta|rc)"),
                                           QRegularExpression::CaseInsensitiveOption);
    return regExp.match(versionString.trimmed()).hasMatch();
}

}  // namespace

QGCVersionCheck::QGCVersionCheck(QObject* parent)
    : QObject(parent)
{}

QGCVersionCheck* QGCVersionCheck::instance()
{
    return _qgcVersionCheckInstance();
}

bool QGCVersionCheck::isNewerVersion(const QString& currentVersion, const QString& latestVersion)
{
    const std::optional<QVersionNumber> current = _parseVersion(currentVersion);
    const std::optional<QVersionNumber> latest = _parseVersion(latestVersion);
    if (!current || !latest) {
        return false;
    }
    if (*latest == *current) {
        // The release itself is newer than a build made on the way to it
        return _isPrerelease(currentVersion) && !_isPrerelease(latestVersion);
    }
    return *latest > *current;
}

QString QGCVersionCheck::versionFromFile(const QByteArray& content)
{
    const QJsonDocument json = QJsonDocument::fromJson(content);
    if (json.isObject()) {
        return json.object().value(QStringLiteral("tag_name")).toString().trimmed();
    }
    const qsizetype lineEnd = content.indexOf('\n');
    return QString::fromUtf8(lineEnd < 0 ? content : content.left(lineEnd)).trimmed();
}

bool QGCVersionCheck::shouldNotify(const QString& latestVersion, const QString& lastNotifiedVersion)
{
    const std::optional<QVersionNumber> latest = _parseVersion(latestVersion);
    if (!latest) {
        return false;
    }

    const std::optional<QVersionNumber> lastNotified = _parseVersion(lastNotifiedVersion);
    return !lastNotified || (*latest > *lastNotified);
}

void QGCVersionCheck::start()
{
    if (!_parseVersion(QCoreApplication::applicationVersion())) {
        return;
    }

    const QString versionCheckFile = QGCCorePlugin::instance()->stableVersionCheckFileUrl();
    if (versionCheckFile.isEmpty()) {
        return;
    }

    QGCFileDownload* const download = new QGCFileDownload(this);
    (void) connect(download, &QGCFileDownload::finished, this,
                   [this, download](bool success, const QString& localFile, const QString& errorMsg) {
                       download->deleteLater();
                       _downloadComplete(success, localFile, errorMsg);
                   });
    if (!download->start(versionCheckFile)) {
        qCDebug(QGCVersionCheckLog) << "Download QGC stable version failed to start" << download->errorString();
        download->deleteLater();
    }
}

void QGCVersionCheck::_downloadComplete(bool success, const QString& localFile, const QString& errorMsg)
{
    if (!success) {
        if (!errorMsg.isEmpty()) {
            qCDebug(QGCVersionCheckLog) << "Download QGC stable version failed" << errorMsg;
        }
        return;
    }

    QFile versionFile(localFile);
    if (!versionFile.open(QIODevice::ReadOnly)) {
        return;
    }

    const QString version = versionFromFile(versionFile.readAll());
    qCDebug(QGCVersionCheckLog) << "Latest release:" << version;

    if (!isNewerVersion(QCoreApplication::applicationVersion(), version)) {
        return;
    }

    _newStableVersion = version;
    emit newStableVersionChanged();

    Fact* const lastNotifiedFact = SettingsManager::instance()->appSettings()->lastNotifiedStableVersion();
    if (shouldNotify(version, lastNotifiedFact->rawValue().toString())) {
        lastNotifiedFact->setRawValue(version);
        const QString url = QGCCorePlugin::instance()->stableDownloadUrl();
        qgcApp()->showAppMessage(
            tr("There is a newer version of %1 available. You can download it from <a href=\"%2\">%2</a>.")
                .arg(QCoreApplication::applicationName(), url),
            tr("New Version Available"));
    }
}
