# ============================================================================
# AIS Module
# Ships reported by the vehicle's AIS receiver, for collision awareness on the water
# ============================================================================

target_sources(${CMAKE_PROJECT_NAME}
    PRIVATE
        AISNmeaDecoder.cc
        AISNmeaDecoder.h
        AISNmeaLink.cc
        AISNmeaLink.h
        AISVessel.cc
        AISVessel.h
        AISVesselManager.cc
        AISVesselManager.h
)

target_include_directories(${CMAKE_PROJECT_NAME} PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
