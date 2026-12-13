#pragma once

#include "UnitTest.h"

class NoFlyZonesTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _cellOf();
    void _overpassQuery();
    void _parseReply();
    void _parseReplyNotOverpass();
    void _distanceToSegment();
    void _findConflicts();
    void _radiusFollowsSetting();
    void _seaports();
};
