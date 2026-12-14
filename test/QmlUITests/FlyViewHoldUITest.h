#pragma once

#include "QmlUITestBase.h"

/// Boats, rovers and subs pause by holding where they are: the action bar offers Hold, which asks for no altitude
/// and holds the position and altitude the vehicle has.
class FlyViewHoldUITest : public QmlUITestBase
{
    Q_OBJECT

private slots:
    void _testHoldsWithoutAltitude_data();
    void _testHoldsWithoutAltitude();
};
