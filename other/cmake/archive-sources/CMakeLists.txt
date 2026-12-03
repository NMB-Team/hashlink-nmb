cmake_minimum_required(VERSION 3.21...3.24)

if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
    project(MintaArchiveSources NONE)
endif()

include(FetchContent)

get_filename_component(_include_dir "${CMAKE_CURRENT_LIST_DIR}/../../../include" ABSOLUTE)

function(minta_fetch_archive_source name directory source_file url sha256)
    set(source_dir "${_include_dir}/${directory}")
    if(EXISTS "${source_dir}/${source_file}")
        return()
    endif()

    FetchContent_Declare(${name}
        URL "${url}"
        URL_HASH "SHA256=${sha256}"
        SOURCE_DIR "${source_dir}"
    )
    if(POLICY CMP0169)
        cmake_policy(SET CMP0169 OLD)
    endif()
    FetchContent_Populate(${name})
endfunction()

minta_fetch_archive_source(update_zlibng zlib-ng arch/generic/adler32_c.c
    https://github.com/zlib-ng/zlib-ng/archive/refs/tags/2.3.3.tar.gz
    f9c65aa9c852eb8255b636fd9f07ce1c406f061ec19a2e7d508b318ca0c907d1
)
minta_fetch_archive_source(update_minizipng minizip-ng mz_zip_rw.c
    https://github.com/zlib-ng/minizip-ng/archive/refs/tags/4.2.2.tar.gz
    71af7b9799856d8b03619df3949e9c1be9703f8de0795af71399ba283cb27aac
)
