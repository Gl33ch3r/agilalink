# ============================================================================
# AIS Unit Tests
# Tests for ships reported over AIS and their closest approach
# ============================================================================

target_sources(
    QGCUnitTests
    PRIVATE
        AISNmeaDecoderTest.cc
        AISNmeaDecoderTest.h
        AISVesselManagerTest.cc
        AISVesselManagerTest.h
)

target_include_directories(QGCUnitTests PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

add_qgc_test(AISNmeaDecoderTest LABELS Unit)
add_qgc_test(AISVesselManagerTest LABELS Unit)
