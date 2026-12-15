# Additional clean files
cmake_minimum_required(VERSION 3.16)

if("${CONFIG}" STREQUAL "" OR "${CONFIG}" STREQUAL "Debug")
  file(REMOVE_RECURSE
  "CMakeFiles/CadenceApp_autogen.dir/AutogenUsed.txt"
  "CMakeFiles/CadenceApp_autogen.dir/ParseCache.txt"
  "CadenceApp_autogen"
  )
endif()
