set(INTEGRATION_CHECKS "")
add_nsx_module(INTEGRATION_CHECKS ${CMAKE_CURRENT_SOURCE_DIR}/ram64x8K.nsx)
add_nsx_module(INTEGRATION_CHECKS ${CMAKE_CURRENT_SOURCE_DIR}/rom64x2K.nsx)
add_nsx_module(INTEGRATION_CHECKS ${CMAKE_CURRENT_SOURCE_DIR}/clint.nsx)
add_nsx_module(INTEGRATION_CHECKS ${CMAKE_CURRENT_SOURCE_DIR}/uart.nsx)

add_custom_target(integration
    DEPENDS ${INTEGRATION_CHECKS}
)
export_nsx_headers(integration)
