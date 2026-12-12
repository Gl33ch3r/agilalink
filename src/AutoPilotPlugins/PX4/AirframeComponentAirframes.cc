#include "AirframeComponentAirframes.h"

#include <QtCore/QFile>
#include <QtCore/QHash>
#include <QtCore/QStringList>

QMap<QString, AirframeComponentAirframes::AirframeType_t*> AirframeComponentAirframes::rgAirframeTypes;

QMap<QString, AirframeComponentAirframes::AirframeType_t*>& AirframeComponentAirframes::get() {

#if 0
    // Set a single airframe to prevent the UI from going crazy
    if (rgAirframeTypes.count() == 0) {
        // Standard planes
        AirframeType_t *standardPlane = new AirframeType_t;
        standardPlane->name = "Standard Airplane";
        standardPlane->imageResource = "qrc:/qmlimages/Airframe/Plane.svg";
        AirframeInfo_t *easystar = new AirframeInfo_t;
        easystar->name = "Multiplex Easystar 1/2";
        easystar->autostartId = 2100;
        standardPlane->rgAirframeInfo.append(easystar);
        rgAirframeTypes.insert("StandardPlane", standardPlane);
        qDebug() << "Adding plane config";

        // Flying wings
    }
#endif

    return rgAirframeTypes;
}

QList<AirframeComponentAirframes::AirframeType_t*> AirframeComponentAirframes::sortedTypes()
{
    // Standard airframes show first so users don't have to scroll past the
    // exotic frames to find a regular quad. The remainder follows in QMap
    // (alphabetical) order.
    static const char *priorityNames[] = {
        "Quadrotor x",
        "Standard Plane",
        "Standard VTOL",
    };

    QList<AirframeType_t*> sorted;
    for (const char *name : priorityNames) {
        AirframeType_t *type = rgAirframeTypes.value(QLatin1String(name), nullptr);
        if (type) {
            sorted.append(type);
        }
    }
    for (AirframeType_t *type : rgAirframeTypes) {
        if (!sorted.contains(type)) {
            sorted.append(type);
        }
    }

    return sorted;
}

bool AirframeComponentAirframes::find(int autostartId, QString& typeName, QString& vehicleName)
{
    for (const AirframeType_t* type : std::as_const(rgAirframeTypes)) {
        for (const AirframeInfo_t* info : std::as_const(type->rgAirframeInfo)) {
            if (info->autostartId == autostartId) {
                typeName = type->name;
                vehicleName = info->name;
                return true;
            }
        }
    }

    return false;
}

QString AirframeComponentAirframes::sharedImage(const QString& group, const QString& image)
{
    // PX4 image name -> AirframeType<name>.svg, the pictures used by the ArduPilot Frame page
    static const QHash<QString, QString> byImage = {
        {QStringLiteral("QuadRotorX"), QStringLiteral("Quad")},
        {QStringLiteral("QuadRotorWide"), QStringLiteral("Quad")},
        {QStringLiteral("QuadRotorPlus"), QStringLiteral("QuadPlus")},
        {QStringLiteral("QuadRotorH"), QStringLiteral("QuadH")},
        {QStringLiteral("HexaRotorX"), QStringLiteral("Hexa")},
        {QStringLiteral("HexaRotorPlus"), QStringLiteral("HexaPlus")},
        {QStringLiteral("OctoRotorX"), QStringLiteral("Octa")},
        {QStringLiteral("OctoRotorPlus"), QStringLiteral("OctaPlus")},
        {QStringLiteral("OctoRotorXCoaxial"), QStringLiteral("OctaQuad")},
        {QStringLiteral("OctoRotorPlusCoaxial"), QStringLiteral("OctaQuad")},
        {QStringLiteral("DodecaRotorXCoaxial"), QStringLiteral("DodecaHexa")},
        {QStringLiteral("Y6A"), QStringLiteral("Y6")},
        {QStringLiteral("Y6B"), QStringLiteral("Y6")},
        {QStringLiteral("YPlus"), QStringLiteral("Tri")},
        {QStringLiteral("YMinus"), QStringLiteral("Tri")},
        {QStringLiteral("Helicopter"), QStringLiteral("Heli")},
        {QStringLiteral("HelicopterCoaxial"), QStringLiteral("Coax")},
        {QStringLiteral("Plane"), QStringLiteral("PlaneConventional")},
        {QStringLiteral("PlaneVTail"), QStringLiteral("PlaneVTail")},
        {QStringLiteral("PlaneATail"), QStringLiteral("PlaneVTail")},
        {QStringLiteral("FlyingWing"), QStringLiteral("PlaneDelta")},
        {QStringLiteral("VTOLPlane"), QStringLiteral("VtolConventional")},
        {QStringLiteral("VTOLPlaneOcto"), QStringLiteral("VtolOcta")},
        {QStringLiteral("VTOLTiltRotor"), QStringLiteral("VtolTiltQuad")},
        {QStringLiteral("VTOLQuadRotorTailSitter"), QStringLiteral("VtolTailsitterQuad")},
        {QStringLiteral("VTOLDuoRotorTailSitter"), QStringLiteral("VtolTailsitterDuo")},
        {QStringLiteral("Boat"), QStringLiteral("Boat")},
        {QStringLiteral("Rover"), QStringLiteral("Rover")},
        {QStringLiteral("Vectored6DofUUV"), QStringLiteral("Sub")},
        {QStringLiteral("Airship"), QStringLiteral("Airship")},
        {QStringLiteral("Autogyro"), QStringLiteral("Autogyro")},
        {QStringLiteral("Balloon"), QStringLiteral("Balloon")},
        {QStringLiteral("FreeFlyer"), QStringLiteral("FreeFlyer")},
        {QStringLiteral("AirframeSimulation"), QStringLiteral("Simulation")},
    };
    // Groups PX4 ships without a picture of their own
    static const QHash<QString, QString> byGroup = {
        {QStringLiteral("VTOL Tailsitter"), QStringLiteral("VtolTailsitterDuo")},
        {QStringLiteral("Underwater Robot"), QStringLiteral("Sub")},
    };

    QString name = byGroup.value(group);
    if (name.isEmpty()) {
        name = byImage.value(image);
    }
    if (name.isEmpty()) {
        return QString();
    }

    const QString path = QStringLiteral(":/qmlimages/AirframeType%1.svg").arg(name);
    return QFile::exists(path) ? QStringLiteral("qrc") + path : QString();
}

void AirframeComponentAirframes::insert(QString& group, QString& image, QString& name, int id,
                                        const QString& vehicleClass)
{
    static const QStringList knownCategories = {
        QStringLiteral("Copter"),
        QStringLiteral("Plane"),
        QStringLiteral("VTOL"),
        QStringLiteral("Rover"),
    };
    const QString category = knownCategories.contains(vehicleClass) ? vehicleClass : QStringLiteral("Other");

    AirframeType_t *g;
    if (!rgAirframeTypes.contains(group)) {
        g = new AirframeType_t;
        g->name = group;
        g->category = category;

        g->imageResource = sharedImage(group, image);
        if (g->imageResource.isEmpty()) {
            g->imageResource = QStringLiteral("qrc:/qmlimages/AirframeTypeUnknown.svg");
        }

        rgAirframeTypes.insert(group, g);
    } else {
        g = rgAirframeTypes.value(group);
        if (g->category != category) {
            g->category = QStringLiteral("Other");
        }
    }

    AirframeInfo_t *i = new AirframeInfo_t;
    i->name = name;
    i->autostartId = id;

    g->rgAirframeInfo.append(i);
}

void AirframeComponentAirframes::clear() {

    // Run through all and delete them
    for (int tindex = 0; tindex < AirframeComponentAirframes::get().count(); tindex++) {

        const AirframeComponentAirframes::AirframeType_t* pType = AirframeComponentAirframes::get().values().at(tindex);

        for (int index = 0; index < pType->rgAirframeInfo.count(); index++) {
            const AirframeComponentAirframes::AirframeInfo_t* pInfo = pType->rgAirframeInfo.at(index);
            delete pInfo;
        }

        delete pType;
    }

    rgAirframeTypes.clear();
}
