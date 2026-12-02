if(DEFINED MINTA_COMPAT_EXPORT_SOURCE)
    if(MINTA_COMPAT_MSVC)
        execute_process(
            COMMAND "${MINTA_COMPAT_EXPORT_TOOL}" /dump /nologo /exports "${MINTA_COMPAT_EXPORT_SOURCE}"
            OUTPUT_VARIABLE _exports
            COMMAND_ERROR_IS_FATAL ANY
        )
    else()
        execute_process(
            COMMAND "${MINTA_COMPAT_EXPORT_TOOL}" -p "${MINTA_COMPAT_EXPORT_SOURCE}"
            OUTPUT_VARIABLE _exports
            COMMAND_ERROR_IS_FATAL ANY
        )
    endif()

    string(REGEX MATCHALL "[^\r\n]+" _lines "${_exports}")
    set(_symbols)

    foreach(_line IN LISTS _lines)
        if(MINTA_COMPAT_MSVC)
            if(_line MATCHES "^[ \t]*[0-9]+[ \t]+[0-9A-Fa-f]+[ \t]+[0-9A-Fa-f]+[ \t]+([A-Za-z_][^ \t]*)")
                list(APPEND _symbols "${CMAKE_MATCH_1}")
            endif()
        elseif(_line MATCHES "^[ \t]*\\[[ \t]*[0-9]+\\][ \t]+([A-Za-z_][^ \t]*)")
            list(APPEND _symbols "${CMAKE_MATCH_1}")
        endif()
    endforeach()

    if(NOT _symbols)
        message(FATAL_ERROR "No MintaVM exports found for the libhl compatibility library")
    endif()

    list(REMOVE_DUPLICATES _symbols)
    list(SORT _symbols)
    set(_definition "LIBRARY libhl\nEXPORTS\n")

    foreach(_symbol IN LISTS _symbols)
        string(APPEND _definition "    ${_symbol}=libminta.${_symbol}\n")
    endforeach()

    file(WRITE "${MINTA_COMPAT_DEFINITION}" "${_definition}")
    return()
endif()

if(WIN32)
    set(_minta_compat_definition "${CMAKE_CURRENT_BINARY_DIR}/libhl_compat.def")
    set(_minta_compat_import "$<TARGET_FILE_DIR:libminta>/libhl.lib")

    if(MSVC)
        set(_minta_export_tool "${CMAKE_LINKER}")
        string(TOUPPER "${CMAKE_C_COMPILER_ARCHITECTURE_ID}" _minta_compat_machine)

        if(_minta_compat_machine STREQUAL "WIN32")
            set(_minta_compat_machine X86)
        endif()

        set(_minta_compat_link "${CMAKE_LINKER}"
            /NOLOGO /DLL /NOENTRY /IGNORE:4001 "/MACHINE:${_minta_compat_machine}"
            "/DEF:${_minta_compat_definition}"
            "/OUT:$<TARGET_FILE_DIR:libminta>/libhl.dll"
            "/IMPLIB:${_minta_compat_import}"
        )
    else()
        set(_minta_export_tool "${CMAKE_OBJDUMP}")
        set(_minta_compat_import "$<TARGET_FILE_DIR:libminta>/libhl.dll.a")
        set(_minta_compat_link "${CMAKE_C_COMPILER}"
            -shared -nostdlib -Wl,--entry,0
            "-Wl,--out-implib,${_minta_compat_import}"
            "${_minta_compat_definition}" -o "$<TARGET_FILE_DIR:libminta>/libhl.dll"
        )
    endif()

    add_custom_target(minta_libhl_compat ALL
        COMMAND "${CMAKE_COMMAND}"
            "-DMINTA_COMPAT_EXPORT_SOURCE=$<TARGET_FILE:libminta>"
            "-DMINTA_COMPAT_EXPORT_TOOL=${_minta_export_tool}"
            "-DMINTA_COMPAT_MSVC=${MSVC}"
            "-DMINTA_COMPAT_DEFINITION=${_minta_compat_definition}"
            -P "${CMAKE_CURRENT_LIST_FILE}"
        COMMAND ${_minta_compat_link}
        VERBATIM
    )
    add_dependencies(minta_libhl_compat libminta)

    add_library(libhl INTERFACE)
    add_dependencies(libhl minta_libhl_compat)
    target_include_directories(libhl INTERFACE "${CMAKE_CURRENT_SOURCE_DIR}/src")
    target_link_libraries(libhl INTERFACE "${_minta_compat_import}")

    install(FILES "$<TARGET_FILE_DIR:libminta>/libhl.dll" DESTINATION ${CMAKE_INSTALL_BINDIR})
    install(FILES "${_minta_compat_import}" DESTINATION ${CMAKE_INSTALL_LIBDIR})
else()
    add_library(libhl ALIAS libminta)

    if(APPLE)
        set(_minta_compat_names libhl.dylib libhl.1.dylib libhl.2.dylib)
    else()
        set(_minta_compat_names libhl.so libhl.so.1 libhl.so.2)
    endif()

    foreach(_name IN LISTS _minta_compat_names)
        add_custom_command(TARGET libminta POST_BUILD
            COMMAND "${CMAKE_COMMAND}" -E create_symlink
                "$<TARGET_FILE_NAME:libminta>" "$<TARGET_FILE_DIR:libminta>/${_name}"
            VERBATIM
        )
        install(FILES "$<TARGET_FILE_DIR:libminta>/${_name}" DESTINATION ${CMAKE_INSTALL_LIBDIR})
    endforeach()
endif()
