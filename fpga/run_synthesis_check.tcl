# Checks that the core can be built for the A7-Lite 200T, and how large and how fast it is.
# It does not make a bitstream and does not need the board.
#
# In Vivado: Tools > Run Tcl Script..., then pick this file. It can take a long time.
#
#   1. Synthesizes riscv_core alone, with a 50 MHz clock.
#   2. Saves the reports in Documents/Vivado/riscv_core_synth.

set repo [file normalize [file join [file dirname [info script]] ..]]
set home [expr {[info exists ::env(USERPROFILE)] ? $::env(USERPROFILE) : $::env(HOME)}]
set out  [file normalize [file join $home Documents Vivado riscv_core_synth]]
source [file join $repo fpga core_files.tcl]

set open_name [current_project -quiet]
if {$open_name eq "riscv_core_sim"} {
    catch { close_sim -force -quiet }
    close_project
} elseif {$open_name ne ""} {
    error "Close the project $open_name first, then run this script again."
}

file mkdir $out
set clock_file [file join $out clock.xdc]
set handle [open $clock_file w]
puts $handle "create_clock -name clock -period 20.000 \[get_ports clock\]"
close $handle

create_project -in_memory -part xc7a200tfbg484-2
foreach f $sources { read_verilog -sv [file join $repo $f] }
read_verilog -sv [file join $repo fpga riscv_core_synth.sv]
read_xdc -mode out_of_context $clock_file

synth_design -top riscv_core_synth -part xc7a200tfbg484-2 -mode out_of_context

report_utilization    -file [file join $out utilization.txt]
report_timing_summary -file [file join $out timing.txt]
report_drc            -file [file join $out drc.txt]

set slack   [get_property SLACK [get_timing_paths -max_paths 1 -setup]]
set latches [llength [get_cells -hierarchical -quiet -filter {REF_NAME =~ LD*}]]
set luts    [llength [get_cells -hierarchical -quiet -filter {REF_NAME =~ LUT*}]]
set text "Synthesis finished\nLUT cells: $luts (the chip has 134600)\nLatches: $latches (must be 0)\nSlack at 50 MHz: $slack ns (0 or more is good; an estimate before placement)"
set handle [open [file join $out summary.log] w]
puts $handle $text
close $handle
puts "\n===== SUMMARY =====\n$text\n\nThe reports are in $out"
