# OPTIONAL DIAGNOSTIC ONLY: source after cdc_trial.sdc.
# No physical SPI timing proof or release acceptance claimed.
# Vendor APF samples externally held rx_byte asynchronously into two data stages.
# Delayed synchronized rx_byte_done qualifies the byte; neither later data stage
# nor done-event synchronization stages are relaxed here.
set bridge {*io_bridge_peripheral:ibs|*}
seta_bundle $bridge {\|rx_byte\[[0-9]+\]$} {\|rx_byte_1\[[0-9]+\]$} 20.0 apf_spi_byte 8
seta_first $bridge {\|synch_3:s03\|stage_1(\[0\])?$} apf_spi_done 1
# Verify names and count after MAP. Do not apply if physical SPI pulse/hold budget
# cannot be established. No global clock-group exception.
