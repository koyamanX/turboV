cmake_minimum_required(VERSION 3.16)

project(turboV)
enable_testing()
include(CTest)

if(DEFINED ENV{NSXC} AND NOT "$ENV{NSXC}" STREQUAL "" AND EXISTS "$ENV{NSXC}")
	set(NSXC "$ENV{NSXC}" CACHE FILEPATH "Path to nsxc compiler" FORCE)
endif()
if(NOT NSXC)
	find_program(NSXC nsxc
		PATHS "${CMAKE_SOURCE_DIR}/../../build"
		REQUIRED
	)
endif()
set(IVERILOG iverilog)
set(VERILATOR verilator)
set(GTKWAVE gtkwave)
set(RISCV_TOOL_PREFIX riscv32-unknown-elf)
set(RISCV_TOOL_VERSION 11.1.0)
set(INSTALL_DIR release)

find_program(RISCV32_GCC ${RISCV_TOOL_PREFIX}-gcc PATHS /tmp/bin ENV PATH REQUIRED)
set(EXTRA_HOST_INC "")
if(EXISTS "/tmp/host-tools/root/usr/include")
	set(EXTRA_HOST_INC "-I/tmp/host-tools/root/usr/include")
endif()

list(APPEND NSX_INCLUDE
	"-I${CMAKE_BINARY_DIR}/src"
	"-I${CMAKE_SOURCE_DIR}/src/core"
	"-I${CMAKE_SOURCE_DIR}/src/integration"
	"-I${CMAKE_SOURCE_DIR}/src/wishbone"
	"-I${CMAKE_SOURCE_DIR}"
)
set(NSX_FLAGS
	"--reset-polarity" "active-high"
	"-DENABLE_DEBUG"
)
set(IVERILOG_FLAGS "")
set(VERILATOR_FLAGS "")
set(GTKWAVE_FLAGS "")
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -DENABLE_DEBUG -O3 ${EXTRA_HOST_INC}")

set_property(GLOBAL PROPERTY TURBOV_NSX_SOURCES "")
file(GLOB_RECURSE TURBOV_NSX_HEADERS "${CMAKE_SOURCE_DIR}/src/*.h")

function(add_nsx_module group_var input)
	set_property(GLOBAL APPEND PROPERTY TURBOV_NSX_SOURCES "${input}")
	get_filename_component(stem "${input}" NAME_WE)
	set(stamp "${CMAKE_CURRENT_BINARY_DIR}/${stem}.nsx.checked")
	add_custom_command(
		OUTPUT "${stamp}"
		COMMAND "${NSXC}" ${NSX_FLAGS} ${NSX_INCLUDE} --check "${input}"
		COMMAND "${CMAKE_COMMAND}" -E touch "${stamp}"
		DEPENDS "${input}" ${TURBOV_NSX_HEADERS} "${CMAKE_BINARY_DIR}/src/version.h" "${NSXC}"
		COMMENT "Checking NSX module ${input}"
	)
	set(${group_var} ${${group_var}} "${stamp}" PARENT_SCOPE)
endfunction()

function(add_nsx_bundle top_module output target_mode)
	get_property(bundle_sources GLOBAL PROPERTY TURBOV_NSX_SOURCES)
	list(APPEND bundle_sources ${ARGN})
	list(REMOVE_DUPLICATES bundle_sources)
	add_custom_command(
		OUTPUT "${output}"
		COMMAND "${NSXC}" ${NSX_FLAGS} --target "${target_mode}" ${NSX_INCLUDE} --top "${top_module}" --output "${output}" ${bundle_sources}
		DEPENDS ${bundle_sources} ${TURBOV_NSX_HEADERS} "${CMAKE_BINARY_DIR}/src/version.h" "${NSXC}"
		COMMENT "Generating SystemVerilog ${output} (--target ${target_mode})"
	)
endfunction()

list(APPEND verilator_flags
	"-cc"
	"-sv"
	"-Wno-lint"
	"-Wno-UNOPTFLAT"
	"--trace"
	"--trace-underscore"
	"-Wno-TIMESCALEMOD"
	"-Wno-STMTDLY"
	"-Wno-INFINITELOOP"
	"-O3"
	"--autoflush"
	"-flatten"
)
list(APPEND verilator_include
	"-I${CMAKE_BINARY_DIR}/src/"
	"-I${CMAKE_BINARY_DIR}/src/core"
	"-I${CMAKE_BINARY_DIR}/src/wishbone"
	"-I${CMAKE_BINARY_DIR}/src/integration"
	"-I${CMAKE_SOURCE_DIR}/tests/"
	"-I${CMAKE_CURRENT_BINARY_DIR}"
)
list(APPEND CXX_FLAGS
	"-I${CMAKE_BINARY_DIR}/src/"
	"-I${CMAKE_SOURCE_DIR}/tests/common"
	"-O3"
)
if(EXTRA_HOST_INC)
	list(APPEND CXX_FLAGS "${EXTRA_HOST_INC}")
endif()
string(JOIN " " CXX_FLAGS_STR ${CXX_FLAGS})
set(LDFLAGS "-lpthread")

function(add_verilator module_name)
	add_custom_target(V${module_name} ALL
		COMMAND verilator ${verilator_flags} ${verilator_include} ${CMAKE_CURRENT_BINARY_DIR}/${module_name}.sv --top-module ${module_name} --exe ${CMAKE_CURRENT_SOURCE_DIR}/${module_name}.cpp -CFLAGS "${CXX_FLAGS_STR}" -LDFLAGS "${LDFLAGS}"
		COMMAND cd ${CMAKE_CURRENT_BINARY_DIR}/obj_dir && $(MAKE) -f V${module_name}.mk V${module_name} -j$$(nproc)
		DEPENDS
			${CMAKE_CURRENT_BINARY_DIR}/${module_name}.sv
			${ARGN}
	)
endfunction()

function(export_nsx_headers dirname)
	file(GLOB HEADERS ${CMAKE_CURRENT_SOURCE_DIR}/*.h)
	install(FILES ${HEADERS}
		PERMISSIONS OWNER_READ OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE
		CONFIGURATIONS Debug Release
		RUNTIME DESTINATION ${CMAKE_INSTALL_PREFIX}/include/${dirname}
	)
endfunction()

add_subdirectory(src)
add_subdirectory(tests)
add_subdirectory(simulator)
add_subdirectory(tools)
add_subdirectory(software)
