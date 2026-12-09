set(test_name newlib_test)

enable_language(C ASM)
set(CMAKE_C_COMPILER ${RISCV32_GCC})
set(CMAKE_ASM_COMPILER ${RISCV32_GCC})
set(CMAKE_LINKER ${RISCV32_GCC})
set(CMAKE_C_FLAGS "-march=rv32i -mabi=ilp32 -nostartfiles -ftls-model=local-exec")
set(CMAKE_ASM_FLAGS "${CMAKE_C_FLAGS}")
set(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} -nodefaultlibs -Wl,-u,_start -T ${CMAKE_CURRENT_SOURCE_DIR}/${test_name}.ldS")

execute_process(
	COMMAND ${RISCV32_GCC} -march=rv32i -mabi=ilp32 -print-libgcc-file-name
	OUTPUT_VARIABLE LIBGCC_PATH
	OUTPUT_STRIP_TRAILING_WHITESPACE
)
get_filename_component(LIBGCC_DIR "${LIBGCC_PATH}" DIRECTORY)
execute_process(
	COMMAND ${RISCV32_GCC} -march=rv32i -mabi=ilp32 -print-file-name=include
	OUTPUT_VARIABLE GCC_INCLUDE_DIR
	OUTPUT_STRIP_TRAILING_WHITESPACE
)

include_directories(
	/usr/lib/picolibc/riscv64-unknown-elf/include
	${GCC_INCLUDE_DIR}
)
add_executable(${test_name}.elf
    ${CMAKE_CURRENT_SOURCE_DIR}/${test_name}.c
)
target_link_directories(${test_name}.elf PRIVATE
	/usr/lib/picolibc/riscv64-unknown-elf/lib/rv32i/ilp32
	${LIBGCC_DIR}
)
target_link_libraries(${test_name}.elf
	-Wl,--start-group
	libgloss_turboV
	c
	m
	gcc
	-Wl,--end-group
)
set_target_properties(${test_name}.elf PROPERTIES LINKER_LANGUAGE C)

add_test(NAME ${test_name}
    COMMAND ${CMAKE_BINARY_DIR}/Debug/turboVSim/turboVSim ${CMAKE_CURRENT_BINARY_DIR}/${test_name}.elf
)
set_property(TEST ${test_name} PROPERTY TIMEOUT 10)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/${test_name}.elf
    PERMISSIONS OWNER_READ OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE
    CONFIGURATIONS Debug
    RUNTIME DESTINATION Debug/${test_name}
)
