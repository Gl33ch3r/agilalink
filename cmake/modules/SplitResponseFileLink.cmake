# Linker launcher for MSVC with Ninja: rewrites each @response file one argument per line, then runs the link.
#
# Ninja writes the libraries of a link, among them every Qt resource object library, on one response file line.
# link.exe misreads a line longer than about 16K characters: it splits an argument in two and fails with LNK1181.
#
# Usage, as a target's CXX_LINKER_LAUNCHER: ${CMAKE_COMMAND} -P SplitResponseFileLink.cmake -- <link command...>

set(_command)
set(_past_separator FALSE)
math(EXPR _last "${CMAKE_ARGC} - 1")
foreach(_index RANGE 0 ${_last})
    set(_arg "${CMAKE_ARGV${_index}}")
    if(_past_separator)
        list(APPEND _command "${_arg}")
    elseif(_arg STREQUAL "--")
        set(_past_separator TRUE)
    endif()
endforeach()

foreach(_arg IN LISTS _command)
    if(NOT _arg MATCHES "^@(.+)$")
        continue()
    endif()
    set(_response_file "${CMAKE_MATCH_1}")
    if(NOT EXISTS "${_response_file}")
        continue()
    endif()
    file(READ "${_response_file}" _content)
    separate_arguments(_items WINDOWS_COMMAND "${_content}")
    set(_lines "")
    foreach(_item IN LISTS _items)
        if(_item MATCHES "[ \t]")
            string(APPEND _lines "\"${_item}\"\n")
        else()
            string(APPEND _lines "${_item}\n")
        endif()
    endforeach()
    file(WRITE "${_response_file}" "${_lines}")
endforeach()

execute_process(COMMAND ${_command} RESULT_VARIABLE _result)
if(NOT _result EQUAL 0)
    message(FATAL_ERROR "Link failed: ${_result}")
endif()
