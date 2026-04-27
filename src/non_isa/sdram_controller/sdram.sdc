derive_clock_uncertainty

set_input_delay -clock [get_clocks -include_generated_clocks p_clock] -max 6.0 [get_ports SDRAM_DQ[*]]

# set_output_delay -clock [get_clocks -include_generated_clocks clock] -max 1.8 [get_ports {SDRAM_DQ[*] SDRAM_DQM[*]}]