#pragma once

#include "UnitTest.h"

class OsmOnlineSourceTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _areaCenterIsOnTheGrid();
    void _areaBoundsSpanTheArea();
    void _queryAsksForBuildingsInTheArea();
    void _replyGetsTheAreaBounds();
    void _replyWithoutOsmDataIsRejected();
    void _cachedAreaLoadsWithoutNetwork();
    void _cancelledCachedLoadIsDropped();
};
