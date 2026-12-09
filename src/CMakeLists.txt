set(MAJOR_VERSION 0)
set(MINOR_VERSION 1)
set(REVISION 0)
configure_file(version.h.in version.h)

add_subdirectory(core)
add_subdirectory(integration)
add_subdirectory(wishbone)

add_nsx_bundle(turboV ${CMAKE_CURRENT_BINARY_DIR}/turboV.sv synth)
add_custom_target(turboV_rtl ALL
	DEPENDS ${CMAKE_CURRENT_BINARY_DIR}/turboV.sv core integration wishbone
)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/turboV.sv
	PERMISSIONS OWNER_READ OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE
	CONFIGURATIONS Debug Release
	RUNTIME DESTINATION ${CMAKE_INSTALL_PREFIX}/lib/verilog
)
