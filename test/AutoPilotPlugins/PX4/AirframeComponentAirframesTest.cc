#include "AirframeComponentAirframesTest.h"

#include <QtCore/QFile>
#include <QtTest/QTest>

#include "AirframeComponentAirframes.h"
#include "PX4AirframeLoader.h"

UT_REGISTER_TEST(AirframeComponentAirframesTest, TestLabel::Unit)

void AirframeComponentAirframesTest::_sortedTypesStandardFramesFirst()
{
    // Unit test builds always load the resource based airframe metadata; the
    // load is guarded so repeated calls are no-ops
    PX4AirframeLoader::loadAirframeMetaData();
    QVERIFY2(!AirframeComponentAirframes::get().isEmpty(), "Airframe metadata failed to load");

    const QList<AirframeComponentAirframes::AirframeType_t*> sorted = AirframeComponentAirframes::sortedTypes();
    QCOMPARE(sorted.count(), AirframeComponentAirframes::get().count());

    // The standard airframes show first so users don't have to scroll past the
    // exotic frames to find a regular quad
    const QStringList priorityNames = {
        QStringLiteral("Quadrotor x"),
        QStringLiteral("Standard Plane"),
        QStringLiteral("Standard VTOL"),
    };
    QVERIFY(sorted.count() > priorityNames.count());
    for (int i = 0; i < priorityNames.count(); i++) {
        QCOMPARE(sorted.at(i)->name, priorityNames.at(i));
    }

    // The remaining groups follow in QMap key order (case-sensitive
    // alphabetical) with no duplicates of the priority entries
    for (int i = priorityNames.count(); i < sorted.count(); i++) {
        QVERIFY2(!priorityNames.contains(sorted.at(i)->name),
                 qPrintable(QStringLiteral("Priority group duplicated in remainder: %1").arg(sorted.at(i)->name)));
        if (i > priorityNames.count()) {
            QVERIFY2(sorted.at(i - 1)->name < sorted.at(i)->name,
                     qPrintable(QStringLiteral("Remainder not alphabetical: '%1' before '%2'")
                                    .arg(sorted.at(i - 1)->name, sorted.at(i)->name)));
        }
    }
}

void AirframeComponentAirframesTest::_typeCategory_data()
{
    QTest::addColumn<QString>("group");
    QTest::addColumn<QString>("category");

    QTest::newRow("copter") << QStringLiteral("Quadrotor x") << QStringLiteral("Copter");
    QTest::newRow("plane") << QStringLiteral("Standard Plane") << QStringLiteral("Plane");
    QTest::newRow("vtol") << QStringLiteral("Standard VTOL") << QStringLiteral("VTOL");
    QTest::newRow("rover") << QStringLiteral("Rover") << QStringLiteral("Rover");
    QTest::newRow("other class") << QStringLiteral("Balloon") << QStringLiteral("Other");
    QTest::newRow("mixed classes") << QStringLiteral("Simulation") << QStringLiteral("Other");
}

void AirframeComponentAirframesTest::_typeCategory()
{
    QFETCH(QString, group);
    QFETCH(QString, category);

    PX4AirframeLoader::loadAirframeMetaData();

    const AirframeComponentAirframes::AirframeType_t* type = AirframeComponentAirframes::get().value(group, nullptr);
    QVERIFY2(type, qPrintable(QStringLiteral("Airframe group not found: %1").arg(group)));
    QCOMPARE(type->category, category);
}

void AirframeComponentAirframesTest::_sharedImage_data()
{
    QTest::addColumn<QString>("group");
    QTest::addColumn<QString>("image");
    QTest::addColumn<QString>("expected");

    QTest::newRow("quad x") << QStringLiteral("Quadrotor x") << QStringLiteral("QuadRotorX") << QStringLiteral("Quad");
    QTest::newRow("quad +") << QStringLiteral("Quadrotor +") << QStringLiteral("QuadRotorPlus") << QStringLiteral("QuadPlus");
    QTest::newRow("hexa coax") << QStringLiteral("Hexarotor Coaxial") << QStringLiteral("Y6B") << QStringLiteral("Y6");
    QTest::newRow("tricopter") << QStringLiteral("Tricopter Y+") << QStringLiteral("YPlus") << QStringLiteral("Tri");
    QTest::newRow("plane") << QStringLiteral("Standard Plane") << QStringLiteral("Plane") << QStringLiteral("PlaneConventional");
    QTest::newRow("flying wing") << QStringLiteral("Flying Wing") << QStringLiteral("FlyingWing") << QStringLiteral("PlaneDelta");
    QTest::newRow("vtol") << QStringLiteral("Standard VTOL") << QStringLiteral("VTOLPlane") << QStringLiteral("VtolConventional");
    QTest::newRow("tailsitter by group") << QStringLiteral("VTOL Tailsitter") << QStringLiteral("AirframeUnknown") << QStringLiteral("VtolTailsitterDuo");
    QTest::newRow("uuv by group") << QStringLiteral("Underwater Robot") << QStringLiteral("AirframeUnknown") << QStringLiteral("Sub");
}

void AirframeComponentAirframesTest::_sharedImage()
{
    QFETCH(QString, group);
    QFETCH(QString, image);
    QFETCH(QString, expected);

    QCOMPARE(AirframeComponentAirframes::sharedImage(group, image),
             QStringLiteral("qrc:/qmlimages/AirframeType%1.svg").arg(expected));
    QVERIFY(AirframeComponentAirframes::sharedImage(QStringLiteral("Mystery"), QStringLiteral("NoSuchImage")).isEmpty());
}

void AirframeComponentAirframesTest::_everyGroupHasSharedImage()
{
    PX4AirframeLoader::loadAirframeMetaData();
    QVERIFY(!AirframeComponentAirframes::get().isEmpty());

    // Every PX4 group shown in the bundled metadata uses an ArduPilot Frame page picture
    for (const AirframeComponentAirframes::AirframeType_t* type : std::as_const(AirframeComponentAirframes::get())) {
        QVERIFY2(type->imageResource.startsWith(QStringLiteral("qrc:/qmlimages/AirframeType")),
                 qPrintable(QStringLiteral("%1 -> %2").arg(type->name, type->imageResource)));
        QVERIFY2(type->imageResource != QStringLiteral("qrc:/qmlimages/AirframeTypeUnknown.svg"),
                 qPrintable(QStringLiteral("No picture for %1").arg(type->name)));
        QVERIFY(QFile::exists(type->imageResource.mid(3)));
    }
}
