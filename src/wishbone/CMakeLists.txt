set(WISHBONE_CHECKS "")
add_nsx_module(WISHBONE_CHECKS ${CMAKE_CURRENT_SOURCE_DIR}/wishbone_master.nsx)
add_nsx_module(WISHBONE_CHECKS ${CMAKE_CURRENT_SOURCE_DIR}/wishbone_slave.nsx)
add_nsx_module(WISHBONE_CHECKS ${CMAKE_CURRENT_SOURCE_DIR}/wishbone_syscon.nsx)

add_custom_target(wishbone
    DEPENDS ${WISHBONE_CHECKS}
)
export_nsx_headers(wishbone)
