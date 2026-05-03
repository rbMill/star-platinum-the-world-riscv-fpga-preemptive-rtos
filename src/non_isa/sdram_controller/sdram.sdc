derive_clock_uncertainty


set_input_delay -clock [get_clocks -include_generated_clocks clock] -max 6.0 [get_ports SDRAM_DQ[*]]
set_output_delay -clock [get_clocks -include_generated_clocks clock] -max 1.8 [get_ports {SDRAM_DQ[*] SDRAM_DQM[*] SDRAM_BA[*] SDRAM_ADDR[*] SDRAM_CKE SDRAM_CS_N SDRAM_RAS_N SDRAM_CAS_N SDRAM_WE_N}]