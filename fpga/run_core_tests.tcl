# Runs all core tests in Vivado, one after the other, and prints a summary.
#
# In Vivado: Tools > Run Tcl Script..., then pick this file. It can be run again at any time.
#
#   1. Makes the project riscv_core_sim in Documents/Vivado, or opens it if it exists.
#   2. Adds the processor files from this repository. Nothing is copied.
#   3. Runs tb_trap_handler, tb_core_fixes and tb_core_timer.
#   4. Saves one log for each test in the project folder.

set repo [file normalize [file join [file dirname [info script]] ..]]
set home [expr {[info exists ::env(USERPROFILE)] ? $::env(USERPROFILE) : $::env(HOME)}]
set proj [file normalize [file join $home Documents Vivado riscv_core_sim]]

source [file join $repo fpga core_files.tcl]
set tests {
    tb/tb_trap_handler.sv
    tb/core/axi_memory.sv
    tb/core/tb_core_timer.sv
    tb/core/tb_core_fixes.sv
    tb/core/core_timer.mem
    tb/core/core_fixes.mem
}

# Use the project again if it exists. The files are links, so it always has the latest code.
set open_name [current_project -quiet]
if {$open_name eq "riscv_core_sim"} {
    catch { close_sim -force -quiet }
} elseif {$open_name ne ""} {
    error "Close the project $open_name first, then run this script again."
} elseif {[file exists [file join $proj riscv_core_sim.xpr]]} {
    open_project [file join $proj riscv_core_sim.xpr]
} else {
    create_project riscv_core_sim $proj -part xc7a200tfbg484-2
}

# Add only the files that the project does not have yet.
foreach {fileset names} [list sources_1 $sources sim_1 $tests] {
    set missing {}
    foreach f $names {
        set path [file join $repo $f]
        if {[llength [get_files -quiet $path]] == 0} { lappend missing $path }
    }
    if {[llength $missing] > 0} { add_files -norecurse -fileset $fileset $missing }
}

set_property top riscv_core [get_filesets sources_1]
set_property -name {xsim.simulate.runtime} -value {0ns} -objects [get_filesets sim_1]

set summary {}
foreach test {tb_trap_handler tb_core_fixes tb_core_timer} {
    set verdict "no result: read the messages above"
    if {[catch {
        set_property top $test [get_filesets sim_1]
        update_compile_order -fileset sim_1
        launch_simulation
        run all
    } message]} { set verdict "ERROR: $message" }
    catch { close_sim -force -quiet }

    set log [file join $proj riscv_core_sim.sim sim_1 behav xsim simulate.log]
    if {[file exists $log] && ![string match "ERROR*" $verdict]} {
        file copy -force $log [file join $proj $test.log]
        set handle [open $log]
        foreach line [split [read $handle] "\n"] {
            if {[regexp {^(PASS|FAIL): } $line]} { set verdict $line }
        }
        close $handle
    }
    lappend summary [format "%-16s %s" $test $verdict]
}

set handle [open [file join $proj summary.log] w]
puts $handle [join $summary "\n"]
close $handle
puts "\n===== SUMMARY =====\n[join $summary "\n"]\n\nThe logs are in $proj"
