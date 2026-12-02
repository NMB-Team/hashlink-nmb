cmake_minimum_required(VERSION 3.21)

set(HL_VERSION_MAJOR 2)
set(HL_VERSION_MINOR 0)
set(HL_VERSION_PATCH 0)
set(HL_VERSION ${HL_VERSION_MAJOR}.${HL_VERSION_MINOR}.${HL_VERSION_PATCH})

cmake_policy(SET CMP0042 NEW)
if (${CMAKE_VERSION} VERSION_GREATER_EQUAL 3.24)
	cmake_policy(VERSION 3.24)
endif()

if(WIN32)
    set(CMAKE_SYSTEM_VERSION 10.0)
endif()
project(minta)

execute_process(
    COMMAND git rev-parse HEAD
    WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
    OUTPUT_VARIABLE HL_COMMIT_SHA
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET
)
execute_process(
    COMMAND git log -1 --format=%s
    WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
    OUTPUT_VARIABLE HL_COMMIT_NAME
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET
    ENCODING UTF-8
)
execute_process(
    COMMAND git log -1 --format=%cI
    WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
    OUTPUT_VARIABLE HL_COMMIT_DATE
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET
)
if(NOT HL_COMMIT_SHA)
    set(HL_COMMIT_SHA unknown)
endif()
if(NOT HL_COMMIT_NAME)
    set(HL_COMMIT_NAME unknown)
endif()
if(NOT HL_COMMIT_DATE)
    set(HL_COMMIT_DATE unknown)
endif()
string(HEX "${HL_COMMIT_NAME}" HL_COMMIT_NAME_HEX)
string(REGEX REPLACE "(..)" "\\\\x\\1" HL_COMMIT_NAME_ESCAPED "${HL_COMMIT_NAME_HEX}")

if(MSVC)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
    set(CMAKE_INTERPROCEDURAL_OPTIMIZATION_RELEASE ON)
    add_compile_options(
        $<$<CONFIG:Release>:/Oi>
        $<$<CONFIG:Release>:/Gy>
        $<$<CONFIG:Release>:/Ot>
        $<$<CONFIG:Release>:/Oy>
        $<$<CONFIG:Release>:/GT>
        $<$<CONFIG:Release>:/GS->
        $<$<CONFIG:Release>:/Zc:inline>
    )
    add_link_options(
        $<$<CONFIG:Release>:/OPT:REF>
        $<$<CONFIG:Release>:/OPT:ICF>
    )
endif()

include(GNUInstallDirs)
include(FindPkgConfig)
include(CTest)

set(WITH_VM_DEFAULT OFF)
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64|aarch64|arm64|ARM64)$" OR CMAKE_OSX_ARCHITECTURES MATCHES "x86_64|arm64")
    set(WITH_VM_DEFAULT ON)
endif()

option(WITH_VM "Whether to build the MintaVM virtual machine" ${WITH_VM_DEFAULT})
option(BUILD_SHARED_LIBS "Build using shared libraries" ON)
if(BUILD_SHARED_LIBS)
    # ensure third-party static libs are built with PIC
    set(CMAKE_POSITION_INDEPENDENT_CODE ON)
endif()
if(ANDROID)
    set(_DOWNLOAD_DEPENDENCIES ON)
else()
    set(_DOWNLOAD_DEPENDENCIES OFF)
endif()
option(DOWNLOAD_DEPENDENCIES "Download & build third-party dependencies" ${_DOWNLOAD_DEPENDENCIES})
option(WITH_SYSTEM_PCRE2 "Link libminta against system installation of pcre2" OFF)

if(MSVC)
    if (CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
        set (CMAKE_INSTALL_PREFIX "C:/HaxeToolkit/minta" CACHE PATH "default install path" FORCE)
    endif()
endif()
option(FLAT_INSTALL_TREE "Flat install tree" ${MSVC})
if(FLAT_INSTALL_TREE)
    set(CMAKE_INSTALL_BINDIR .)
    set(CMAKE_INSTALL_LIBDIR .)
endif()
# force Unicode over Multi-byte
if(MSVC)
    add_definitions(-DUNICODE -D_UNICODE)
    add_compile_options(/permissive-)
endif()

if (MINGW)
    add_compile_options(-municode)
    add_link_options(-municode)
endif()

list(APPEND CMAKE_MODULE_PATH
    ${CMAKE_CURRENT_SOURCE_DIR}/other/cmake
)

set(CMAKE_C_STANDARD 23)
set(CMAKE_C_STANDARD_REQUIRED ON)
if(CMAKE_C_COMPILER_ID STREQUAL "MSVC")
    set(CMAKE_C23_STANDARD_COMPILE_OPTION /std:clatest)
    set(CMAKE_C23_EXTENSION_COMPILE_OPTION /std:clatest)
endif()
include(CheckCSourceCompiles)
check_c_source_compiles("
#if defined(_MSC_VER) && !defined(__clang__)
int main(void) { typeof(0) value = 0; return value; }
#else
int main(void) { void *p = nullptr; return p != nullptr; }
#endif
" HL_HAS_C23)
if(NOT HL_HAS_C23)
    message(FATAL_ERROR "MintaVM and HLC require C23 support (-std=c23, -std=c2x, or /std:clatest).")
endif()
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(CMAKE_C_VISIBILITY_PRESET hidden)

# put output in "bin"

set(OUTPUT_DIR ${CMAKE_CURRENT_BINARY_DIR}/bin)
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${OUTPUT_DIR})
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${OUTPUT_DIR})
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY ${OUTPUT_DIR})

# avoid the extra "Debug", "Release" directories
foreach( OUTPUTCONFIG ${CMAKE_CONFIGURATION_TYPES} )
    string( TOUPPER ${OUTPUTCONFIG} OUTPUTCONFIG )
    set( CMAKE_RUNTIME_OUTPUT_DIRECTORY_${OUTPUTCONFIG} ${OUTPUT_DIR} )
    set( CMAKE_LIBRARY_OUTPUT_DIRECTORY_${OUTPUTCONFIG} ${OUTPUT_DIR} )
    set( CMAKE_ARCHIVE_OUTPUT_DIRECTORY_${OUTPUTCONFIG} ${OUTPUT_DIR} )
endforeach()

file(GLOB pcre_srcs
    include/pcre/pcre2_auto_possess.c
    include/pcre/pcre2_chartables.c
    include/pcre/pcre2_compile.c
    include/pcre/pcre2_config.c
    include/pcre/pcre2_context.c
    include/pcre/pcre2_convert.c
    include/pcre/pcre2_dfa_match.c
    include/pcre/pcre2_error.c
    include/pcre/pcre2_extuni.c
    include/pcre/pcre2_find_bracket.c
    include/pcre/pcre2_jit_compile.c
    include/pcre/pcre2_maketables.c
    include/pcre/pcre2_match_data.c
    include/pcre/pcre2_match.c
    include/pcre/pcre2_newline.c
    include/pcre/pcre2_ord2utf.c
    include/pcre/pcre2_pattern_info.c
    include/pcre/pcre2_script_run.c
    include/pcre/pcre2_serialize.c
    include/pcre/pcre2_string_utils.c
    include/pcre/pcre2_study.c
    include/pcre/pcre2_substitute.c
    include/pcre/pcre2_substring.c
    include/pcre/pcre2_tables.c
    include/pcre/pcre2_ucd.c
    include/pcre/pcre2_valid_utf.c
    include/pcre/pcre2_xclass.c
)

file(GLOB std_srcs
    src/std/array.c
    src/std/buffer.c
    src/std/bytes.c
    src/std/cast.c
    src/std/date.c
    src/std/debug.c
    src/std/error.c
    src/std/file.c
    src/std/fun.c
    src/std/maps.c
    src/std/math.c
    src/std/obj.c
    src/std/random.c
    src/std/regexp.c
    src/std/socket.c
    src/std/string.c
    src/std/sys.c
    src/std/track.c
    src/std/types.c
    src/std/ucs2.c
    src/std/thread.c
    src/std/process.c
)

if(CMAKE_SYSTEM_NAME MATCHES "Darwin")
    list(APPEND std_srcs
        include/mdbg/mdbg.c
        include/mdbg/mach_excServer.c
        include/mdbg/mach_excUser.c
    )
endif()

if(ANDROID)
    list(APPEND std_srcs
        src/std/sys_android.c
    )
endif()

if(IOS_PLATFORM)
    list(APPEND std_srcs
        src/std/sys_ios.m
    )
endif()

add_library(libminta
    src/gc.c
    src/trace.c
    ${std_srcs}
)

target_include_directories(libminta
    PUBLIC src
)

# C23 / C++23 are required for features such as unicode strings
target_compile_features(libminta PUBLIC cxx_std_23 c_std_23)

set(public_headers
    src/hl.h
    src/hl_ffi.h
    src/hlc.h
)

set_target_properties(libminta
    PROPERTIES
    PUBLIC_HEADER "${public_headers}"
)

if(MSVC)
    set_target_properties(libminta
        PROPERTIES
        OUTPUT_NAME libminta
    )
else()
    set_target_properties(libminta
        PROPERTIES
        OUTPUT_NAME minta
    )
endif()

set_target_properties(libminta
    PROPERTIES
    VERSION ${HL_VERSION}
    SOVERSION ${HL_VERSION_MAJOR}
    COMPILE_DEFINITIONS "_USRDLL;LIBMINTA_EXPORTS;PCRE2_CODE_UNIT_WIDTH=16"
)

if(WITH_SYSTEM_PCRE2)
    target_link_libraries(libminta pcre2-16)
else()
    target_sources(libminta PRIVATE ${pcre_srcs})
    target_include_directories(libminta PRIVATE include/pcre)
    target_compile_definitions(libminta PRIVATE HAVE_CONFIG_H PCRE2_STATIC)
endif()

if(APPLE)
    target_include_directories(libminta PRIVATE include)
endif()

if(WIN32)
    target_link_libraries(libminta ws2_32 user32 winmm)
else()
    target_link_libraries(libminta m ${CMAKE_DL_LIBS})

    if(ANDROID)
        target_link_libraries(libminta log)
    else()
        target_link_libraries(libminta pthread)
    endif()
endif()

include(other/cmake/libhl_compat.cmake)

function(add_updater_zlibng)
    set(_zlibng_source_dir "${CMAKE_CURRENT_SOURCE_DIR}/include/zlib-ng")
    if(NOT EXISTS "${_zlibng_source_dir}/CMakeLists.txt")
        include(FetchContent)
        FetchContent_Declare(update_zlibng
            URL https://github.com/zlib-ng/zlib-ng/archive/refs/tags/2.3.3.tar.gz
            URL_HASH SHA256=f9c65aa9c852eb8255b636fd9f07ce1c406f061ec19a2e7d508b318ca0c907d1
            SOURCE_DIR "${_zlibng_source_dir}"
        )
        if(POLICY CMP0169)
            cmake_policy(PUSH)
            cmake_policy(SET CMP0169 OLD)
        endif()
        FetchContent_Populate(update_zlibng)
        if(POLICY CMP0169)
            cmake_policy(POP)
        endif()
    endif()
    set(BUILD_SHARED_LIBS OFF)
    set(BUILD_TESTING OFF)
    set(INSTALL_UTILS OFF)
    set(ZLIB_ALIASES OFF)
    set(ZLIB_COMPAT ON)
    set(WITH_ALL_FALLBACKS OFF)
    set(WITH_BENCHMARKS OFF)
    set(WITH_BENCHMARK_APPS OFF)
    set(WITH_FUZZERS OFF)
    set(WITH_GTEST OFF)
    set(WITH_NATIVE_INSTRUCTIONS OFF)
    set(WITH_OPTIM ON)
    set(WITH_RUNTIME_CPU_DETECTION ON)
    add_subdirectory("${_zlibng_source_dir}" ${CMAKE_CURRENT_BINARY_DIR}/zlib-ng EXCLUDE_FROM_ALL)
endfunction()
add_updater_zlibng()

set(_minizipng_source_dir "${CMAKE_CURRENT_SOURCE_DIR}/include/minizip-ng")
if(NOT EXISTS "${_minizipng_source_dir}/mz_zip_rw.c")
    include(FetchContent)
    FetchContent_Declare(update_minizipng
        URL https://github.com/zlib-ng/minizip-ng/archive/refs/tags/4.2.2.tar.gz
        URL_HASH SHA256=71af7b9799856d8b03619df3949e9c1be9703f8de0795af71399ba283cb27aac
        SOURCE_DIR "${_minizipng_source_dir}"
    )
    if(POLICY CMP0169)
        cmake_policy(PUSH)
        cmake_policy(SET CMP0169 OLD)
    endif()
    FetchContent_Populate(update_minizipng)
    if(POLICY CMP0169)
        cmake_policy(POP)
    endif()
endif()

set(UPDATER_SOURCES
    src/update/update.c
    src/update/update_core.c
    src/update/update_http.c
    src/update/update_sha256.c
    src/update/update_util.c
    src/update/bael_update.c
)

set(UPDATE_ARCHIVE_SOURCES
    include/minizip-ng/mz_crypt.c
    include/minizip-ng/mz_os.c
    include/minizip-ng/mz_strm.c
    include/minizip-ng/mz_strm_buf.c
    include/minizip-ng/mz_strm_mem.c
    include/minizip-ng/mz_strm_split.c
    include/minizip-ng/mz_strm_zlib.c
    include/minizip-ng/mz_zip.c
    include/minizip-ng/mz_zip_rw.c
)
if(WIN32)
    list(APPEND UPDATE_ARCHIVE_SOURCES include/minizip-ng/mz_os_win32.c include/minizip-ng/mz_strm_os_win32.c)
else()
    list(APPEND UPDATE_ARCHIVE_SOURCES include/minizip-ng/mz_os_posix.c include/minizip-ng/mz_strm_os_posix.c)
endif()
add_library(update_archive STATIC ${UPDATE_ARCHIVE_SOURCES})
target_include_directories(update_archive PUBLIC "${_minizipng_source_dir}" src/update)
target_link_libraries(update_archive PUBLIC zlib-ng::zlibstatic)

if (WITH_VM)
    if((CMAKE_SYSTEM_PROCESSOR MATCHES "aarch64|arm64|ARM64" AND NOT CMAKE_OSX_ARCHITECTURES MATCHES "x86_64") OR CMAKE_OSX_ARCHITECTURES MATCHES "arm64")
        set(HL_JIT_BACKEND src/jit_aarch64.c src/jit_aarch64_emit.c)
    else()
        set(HL_JIT_BACKEND src/jit_x86_64.c)
    endif()
    add_executable(minta
        src/code.c
        src/jit.c
        src/jit_emit.c
        src/jit_regs.c
        ${HL_JIT_BACKEND}
        src/jit_dump.c
        src/main.c
        ${UPDATER_SOURCES}
        src/module.c
        src/reload.c
        src/debugger.c
        src/profile.c
    )
    # flat package: minta may be copied to <prefix>/bin with libs in <prefix>/lib
    if(FLAT_INSTALL_TREE)
        set(HL_RPATH_LIBDIR lib)
    else()
        set(HL_RPATH_LIBDIR ${CMAKE_INSTALL_LIBDIR})
    endif()
    if(APPLE)
        set_target_properties(minta PROPERTIES
            INSTALL_RPATH "@executable_path;@executable_path/../${HL_RPATH_LIBDIR}"
        )
    elseif (UNIX)
        set_target_properties(minta PROPERTIES
            INSTALL_RPATH "$ORIGIN;$ORIGIN/../${HL_RPATH_LIBDIR}"
        )
    endif()

    target_link_libraries(minta libminta update_archive)
    if(TARGET minta_libhl_compat)
        add_dependencies(minta minta_libhl_compat)
    endif()
    target_compile_definitions(minta PRIVATE
        HL_COMMIT_SHA="${HL_COMMIT_SHA}"
        HL_COMMIT_NAME="${HL_COMMIT_NAME_ESCAPED}"
        HL_COMMIT_DATE="${HL_COMMIT_DATE}"
    )

    if (WIN32)
        target_link_libraries(minta user32 winhttp)
    elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux" OR APPLE)
        find_package(CURL REQUIRED)
        target_link_libraries(minta CURL::libcurl)
    endif()
endif()

if(BUILD_TESTING)

    add_executable(gc_bench other/benchs/gc.c)
    target_link_libraries(gc_bench libminta)

    add_executable(dynobj_bench other/benchs/dynobj.c)
    target_link_libraries(dynobj_bench libminta)
    add_test(NAME dynobj COMMAND dynobj_bench --test)

    add_executable(maps_bench other/benchs/maps.c)
    target_link_libraries(maps_bench libminta)
    add_test(NAME maps COMMAND maps_bench --test)

    if(MINGW)
        target_link_options(gc_bench PRIVATE -mno-unicode)
        target_link_options(dynobj_bench PRIVATE -mno-unicode)
        target_link_options(maps_bench PRIVATE -mno-unicode)
    endif()

    if(WITH_VM)
        add_executable(jit_args_test
            other/tests/jit_args_test.c
            src/code.c
            src/jit.c
            src/jit_emit.c
            src/jit_regs.c
            ${HL_JIT_BACKEND}
            src/jit_dump.c
        )
        target_link_libraries(jit_args_test libminta)
        add_test(NAME jit_arguments COMMAND jit_args_test)

        add_executable(jit_alloc_test
            other/tests/jit_alloc_test.c
            src/code.c
            src/jit.c
            src/jit_emit.c
            src/jit_regs.c
            ${HL_JIT_BACKEND}
            src/jit_dump.c
        )
        target_link_libraries(jit_alloc_test libminta)
        add_test(NAME jit_allocations COMMAND jit_alloc_test)

        add_executable(jit_dynfield_test
            other/tests/jit_dynfield_test.c
            src/code.c
            src/jit.c
            src/jit_emit.c
            src/jit_regs.c
            ${HL_JIT_BACKEND}
            src/jit_dump.c
        )
        target_link_libraries(jit_dynfield_test libminta)
        add_test(NAME jit_dynamic_fields COMMAND jit_dynfield_test)
    endif()

    add_executable(update_test
        other/tests/update_test.c
        ${UPDATER_SOURCES}
    )
    target_include_directories(update_test PRIVATE src/update)
    target_link_libraries(update_test update_archive)
    if(WIN32)
        target_link_libraries(update_test winhttp)
    elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux" OR APPLE)
        find_package(CURL REQUIRED)
        target_link_libraries(update_test CURL::libcurl)
    endif()
    add_test(NAME updater_core COMMAND update_test)
    add_executable(update_http_test
        other/tests/update_http_test.c
        src/update/update_util.c
        src/update/update_core.c
        src/update/update_sha256.c
    )
    target_include_directories(update_http_test PRIVATE src/update)
    target_link_libraries(update_http_test update_archive)
    if(WIN32)
        target_link_libraries(update_http_test winhttp)
    elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux" OR APPLE)
        target_link_libraries(update_http_test CURL::libcurl)
    endif()
    add_test(NAME updater_download_progress COMMAND update_http_test)
    add_executable(bael_test_runner
        other/tests/bael_runner.c
        src/update/update.c
        src/update/bael_update.c
        src/update/update_util.c
        src/update/update_core.c
        src/update/update_sha256.c
    )
    target_include_directories(bael_test_runner PRIVATE src/update)
    target_link_libraries(bael_test_runner update_archive)
    if(MINGW)
        target_link_options(bael_test_runner PRIVATE -municode)
    endif()
    find_package(Python3 COMPONENTS Interpreter QUIET)
    if(Python3_Interpreter_FOUND)
        add_test(NAME bael_lifecycle COMMAND ${Python3_EXECUTABLE} ${CMAKE_SOURCE_DIR}/other/tests/bael_test.py $<TARGET_FILE:bael_test_runner> $<BOOL:${MINGW}>)
        add_test(NAME updater_package COMMAND ${Python3_EXECUTABLE} ${CMAKE_SOURCE_DIR}/other/tests/update_package_test.py)
    endif()

    find_program(
        HAXE_COMPILER
        haxe
    )

    if(WIN32 AND CMAKE_SIZEOF_VOID_P EQUAL 8 AND WITH_VM AND Python3_Interpreter_FOUND AND HAXE_COMPILER)
        add_test(NAME jit_lazy COMMAND ${Python3_EXECUTABLE}
            ${CMAKE_SOURCE_DIR}/other/tests/lazy_jit_test.py $<TARGET_FILE:minta>
            --haxe ${HAXE_COMPILER} --runs 3)
        set_tests_properties(jit_lazy PROPERTIES TIMEOUT 180)
    endif()

    if(WIN32 AND CMAKE_SIZEOF_VOID_P EQUAL 8 AND WITH_VM AND HAXE_COMPILER)
        set(JIT_THROW_HL ${CMAKE_CURRENT_BINARY_DIR}/jit_throw.hl)
        add_custom_command(OUTPUT ${JIT_THROW_HL}
            COMMAND ${HAXE_COMPILER} -cp ${CMAKE_CURRENT_SOURCE_DIR}/other/tests
                -main JitThrow -D hl-ver=1.15.0 -hl ${JIT_THROW_HL}
            DEPENDS other/tests/JitThrow.hx
            VERBATIM)
        add_custom_target(jit_throw_bytecode ALL DEPENDS ${JIT_THROW_HL})
        add_test(NAME jit_throw_eager COMMAND minta --eager-jit ${JIT_THROW_HL})
        add_test(NAME jit_throw_lazy COMMAND minta --lazy-jit ${JIT_THROW_HL})
    endif()

    if(CMAKE_SIZEOF_VOID_P EQUAL 4)
        SET(HAXE_HL_FLAGS -D hl-legacy32)
    endif()

    if(MINGW)
        set(HLC_LIBRARIES dbghelp)
    endif()

    #####################
    # hello.hl

    add_custom_command(OUTPUT ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/hello.hl
        COMMAND ${HAXE_COMPILER}
            ${HAXE_HL_FLAGS}
            -hl ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/hello.hl
            -cp ${CMAKE_SOURCE_DIR}/other/tests -main HelloWorld
    )
    add_custom_target(hello.hl ALL
        DEPENDS ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/hello.hl
    )

    #####################
    # threads.hl

    add_custom_command(OUTPUT ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/threads.hl
        COMMAND ${HAXE_COMPILER}
            ${HAXE_HL_FLAGS}
            -hl ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/threads.hl
            -cp ${CMAKE_SOURCE_DIR}/other/tests -main Threads
    )
    add_custom_target(threads.hl ALL
        DEPENDS ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/threads.hl
    )

    #####################
    # uvsample.hl

    add_custom_command(OUTPUT ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/uvsample.hl
        COMMAND ${HAXE_COMPILER}
            ${HAXE_HL_FLAGS}
            -hl ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/uvsample.hl
            -cp ${CMAKE_SOURCE_DIR}/other/uvsample -main UVSample
    )
    add_custom_target(uvsample.hl ALL
        DEPENDS ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/uvsample.hl
    )

    #####################
    # hello.c

    add_custom_command(OUTPUT ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/hello/hello.c
        COMMAND ${HAXE_COMPILER}
            -hl ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/hello/hello.c
            -cp ${CMAKE_SOURCE_DIR}/other/tests -main HelloWorld
    )
    add_executable(hello
        ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/hello/hello.c
    )
    set_target_properties(hello
        PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/hello
    )
    target_include_directories(hello
        PRIVATE ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/hello
    )
    target_link_libraries(hello
        libminta
        ${HLC_LIBRARIES}
    )

    #####################
    # threads.c

    add_custom_command(OUTPUT ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/threads/threads.c
        COMMAND ${HAXE_COMPILER}
            -hl ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/threads/threads.c
            -cp ${CMAKE_SOURCE_DIR}/other/tests -main Threads
    )
    add_executable(threads
        ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/threads/threads.c
    )
    set_target_properties(threads
        PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/threads
    )
    target_include_directories(threads
        PRIVATE ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/threads
    )
    target_link_libraries(threads
        libminta
        ${HLC_LIBRARIES}
    )

    #####################
    # uvsample.c

    add_custom_command(OUTPUT ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/uvsample/uvsample.c
        COMMAND ${HAXE_COMPILER}
            -hl ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/uvsample/uvsample.c
            -cp ${CMAKE_SOURCE_DIR}/other/uvsample -main UVSample
    )
    add_executable(uvsample
        ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/uvsample/uvsample.c
    )
    set_target_properties(uvsample
        PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/uvsample
    )
    target_include_directories(uvsample
        PRIVATE ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/uvsample
    )
    target_link_libraries(uvsample
        libminta
        uv.hdll
        ${HLC_LIBRARIES}
    )

    #####################
    # header_macro_clashes.c

    add_executable(header_macro_clashes
        ${CMAKE_SOURCE_DIR}/other/tests/header_macro_clashes/header_macro_clashes.c
    )
    set_target_properties(header_macro_clashes
        PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/
    )
    target_link_libraries(header_macro_clashes
        libminta
        ${HLC_LIBRARIES}
    )

    #####################
    # Tests
    if (WITH_VM)
        add_test(NAME version
            COMMAND minta --version
        )
        set_tests_properties(version
            PROPERTIES
            PASS_REGULAR_EXPRESSION "${HL_VERSION}"
        )

        add_test(NAME hello.hl
            COMMAND minta ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/hello.hl
        )
        add_test(NAME threads.hl
            COMMAND minta ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/threads.hl
        )
        add_test(NAME uvsample.hl
            COMMAND minta ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/test/uvsample.hl 6001
        )
    endif()

    add_test(NAME hello
        COMMAND hello
    )
    add_test(NAME threads
        COMMAND threads
    )
    add_test(NAME uvsample
        COMMAND uvsample 6002
    )
endif()

#####################
# Packaging

set(CPACK_OUTPUT_FILE_PREFIX ${OUTPUT_DIR})

set(CPACK_PACKAGE_VENDOR "Haxe Foundation")
set(CPACK_PACKAGE_VERSION_MAJOR ${HL_VERSION_MAJOR})
set(CPACK_PACKAGE_VERSION_MINOR ${HL_VERSION_MINOR})
set(CPACK_PACKAGE_VERSION_PATCH ${HL_VERSION_PATCH})

if(WIN32)
    set(CPACK_GENERATOR "ZIP")
else()
    set(CPACK_GENERATOR "TGZ")
endif()

set(CPACK_RESOURCE_FILE_README "${CMAKE_CURRENT_SOURCE_DIR}/README.md")
set(CPACK_RESOURCE_FILE_LICENSE "${CMAKE_CURRENT_SOURCE_DIR}/LICENSE")

set(HDLL_DESTINATION
    ${CMAKE_INSTALL_LIBDIR}
)

set(INSTALL_TARGETS libminta)
if (TARGET minta)
    list(APPEND INSTALL_TARGETS minta)

    if(WIN32)
        add_custom_command(TARGET minta POST_BUILD
            COMMAND "${CMAKE_COMMAND}" -E copy_if_different
                "$<TARGET_FILE:minta>" "$<TARGET_FILE_DIR:minta>/hl.exe"
            VERBATIM
        )
        install(PROGRAMS "$<TARGET_FILE:minta>" DESTINATION ${CMAKE_INSTALL_BINDIR} RENAME hl.exe)
    else()
        add_custom_command(TARGET minta POST_BUILD
            COMMAND "${CMAKE_COMMAND}" -E create_symlink
                "$<TARGET_FILE_NAME:minta>" "$<TARGET_FILE_DIR:minta>/hl"
            VERBATIM
        )
        install(FILES "$<TARGET_FILE_DIR:minta>/hl" DESTINATION ${CMAKE_INSTALL_BINDIR})
    endif()
endif()

install(
    TARGETS
        ${INSTALL_TARGETS}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
    PUBLIC_HEADER DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
)
install(
    FILES src/hlc_main.c
    TYPE INCLUDE
)

# uninstall target
# https://gitlab.kitware.com/cmake/community/wikis/FAQ#can-i-do-make-uninstall-with-cmake
if(NOT TARGET uninstall)
    configure_file(
        "${CMAKE_CURRENT_SOURCE_DIR}/other/cmake/cmake_uninstall.cmake.in"
        "${CMAKE_CURRENT_BINARY_DIR}/cmake_uninstall.cmake"
        IMMEDIATE @ONLY)

    add_custom_target(uninstall
        COMMAND ${CMAKE_COMMAND} -P ${CMAKE_CURRENT_BINARY_DIR}/cmake_uninstall.cmake)
endif()


if(
    NOT DEFINED ENV{APPVEYOR_REPO_TAG_NAME}
    AND
    DEFINED ENV{APPVEYOR_REPO_COMMIT}
)
    string(SUBSTRING $ENV{APPVEYOR_REPO_COMMIT} 0 7 short_commit)
endif()

if(NOT DEFINED ENV{TRAVIS_TAG} AND DEFINED ENV{TRAVIS_COMMIT})
    string(SUBSTRING $ENV{TRAVIS_COMMIT} 0 7 short_commit)
endif()

if(DEFINED short_commit)
    set(CPACK_PACKAGE_VERSION "${HL_VERSION}+${short_commit}")
endif()


include(CPack)

add_subdirectory(libs)
