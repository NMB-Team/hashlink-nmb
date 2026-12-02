set(NIPA_INCLUDE_DIRS
    ${INCLUDES_BASE_DIR}/mikktspace
    ${INCLUDES_BASE_DIR}/meshoptimizer
    ${INCLUDES_BASE_DIR}/vhacd
    ${INCLUDES_BASE_DIR}/renderdoc
    .
)

add_library(nipa.hdll
    ${INCLUDES_BASE_DIR}/mikktspace/mikktspace.c
    ${INCLUDES_BASE_DIR}/meshoptimizer/allocator.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/clusterizer.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/indexanalyzer.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/indexcodec.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/indexgenerator.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/meshletcodec.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/meshletutils.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/opacitymap.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/overdrawoptimizer.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/partition.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/quantization.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/rasterizer.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/remesher.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/simplifier.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/spatialorder.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/stripifier.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/tangentspace.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/vcacheoptimizer.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/vertexcodec.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/vertexfilter.cpp
    ${INCLUDES_BASE_DIR}/meshoptimizer/vfetchoptimizer.cpp
    mikkt.c
    meshoptimizer.cpp
    vhacd.cpp
    renderdoc.c
)

set_as_hdll(nipa)

target_include_directories(nipa.hdll
    PRIVATE
    ${NIPA_INCLUDE_DIRS}
)

target_link_libraries(nipa.hdll
    libminta
)

install(
    TARGETS
        nipa.hdll
    DESTINATION ${HDLL_DESTINATION}
)
