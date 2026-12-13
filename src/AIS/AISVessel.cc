#include "AISVessel.h"

#include <QtCore/QCoreApplication>

AISVessel::AISVessel(const Info& info, QObject* parent)
    : QObject(parent)
    , _info(info)
{
    _lastUpdate.start();
}

QString AISVessel::typeTextFor(int type)
{
    const auto tr = [](const char* text) { return QCoreApplication::translate("AISVessel", text); };
    if (type == 30) {
        return tr("Fishing");
    }
    if ((type == 31) || (type == 32) || (type == 52)) {
        return tr("Tug");
    }
    if (type == 33) {
        return tr("Dredger");
    }
    if (type == 34) {
        return tr("Diving");
    }
    if (type == 35) {
        return tr("Military");
    }
    if (type == 36) {
        return tr("Sailing");
    }
    if (type == 37) {
        return tr("Pleasure craft");
    }
    if ((type >= 40) && (type <= 49)) {
        return tr("High-speed craft");
    }
    if (type == 50) {
        return tr("Pilot");
    }
    if (type == 51) {
        return tr("Search and rescue");
    }
    if (type == 53) {
        return tr("Port tender");
    }
    if (type == 55) {
        return tr("Law enforcement");
    }
    if (type == 58) {
        return tr("Medical");
    }
    if ((type >= 60) && (type <= 69)) {
        return tr("Passenger");
    }
    if ((type >= 70) && (type <= 79)) {
        return tr("Cargo");
    }
    if ((type >= 80) && (type <= 89)) {
        return tr("Tanker");
    }
    return tr("Vessel");
}

QString AISVessel::statusTextFor(int navStatus)
{
    const auto tr = [](const char* text) { return QCoreApplication::translate("AISVessel", text); };
    switch (navStatus) {
    case 0:
        return tr("Under way");
    case 1:
        return tr("At anchor");
    case 2:
        return tr("Not under command");
    case 3:
        return tr("Restricted manoeuvrability");
    case 4:
        return tr("Constrained by draught");
    case 5:
        return tr("Moored");
    case 6:
        return tr("Aground");
    case 7:
        return tr("Fishing");
    case 8:
        return tr("Under sail");
    case 14:
        return tr("Emergency beacon");
    default:
        return QString();
    }
}

QString AISVessel::label() const
{
    if (!_info.name.isEmpty()) {
        return _info.name;
    }
    if (!_info.callsign.isEmpty()) {
        return _info.callsign;
    }
    return QString::number(_info.mmsi);
}

void AISVessel::update(const Info& info)
{
    // A ship sends its name and size less often than its position: keep what an update leaves out
    Info merged = info;
    if (merged.name.isEmpty()) {
        merged.name = _info.name;
    }
    if (merged.callsign.isEmpty()) {
        merged.callsign = _info.callsign;
    }
    if (qIsNaN(merged.length)) {
        merged.length = _info.length;
        merged.beam = _info.beam;
    }
    if (merged.type == 0) {
        merged.type = _info.type;
    }
    _info = merged;
    _lastUpdate.restart();
    emit infoChanged();
}

void AISVessel::updateStatic(const Info& info)
{
    if (!info.name.isEmpty()) {
        _info.name = info.name;
    }
    if (!info.callsign.isEmpty()) {
        _info.callsign = info.callsign;
    }
    if (info.type != 0) {
        _info.type = info.type;
    }
    if (!qIsNaN(info.length)) {
        _info.length = info.length;
    }
    if (!qIsNaN(info.beam)) {
        _info.beam = info.beam;
    }
    emit infoChanged();
}

void AISVessel::setApproach(double range, double cpaDistance, double cpaTime, bool alert)
{
    _range = range;
    _cpaDistance = cpaDistance;
    _cpaTime = cpaTime;
    _alert = alert;
    emit approachChanged();
}
