# Runs both interrupt tests in Vivado, one after the other.
#
# In Vivado: Tools > Run Tcl Script..., then pick this file. It can be run again at any time.
#
#   1. Makes the project riscv_core_sim in Documents/Vivado, or opens it if it exists.
#   2. Adds the processor files from this repository. Nothing is copied.
#   3. Runs tb_trap_handler, then tb_core_timer.
#   4. Saves both logs in the project folder.

set repo [file normalize [file join [file dirname [info script]] ..]]
set home [expr {[info exists ::env(USERPROFILE)] ? $::env(USERPROFILE) : $::env(HOME)}]
set proj [file normalize [file join $home Documents Vivado riscv_core_sim]]

set sources {
    include/typedefs.sv
    src/control/excpt_typedefs.sv
    src/non_isa/memory_unit/axi_read_block/axi_read_typedef.sv
    src/non_isa/memory_unit/axi_write_block/axi_write_typedef.sv
    src/interface/axi_interface.sv
    src/alu_operators/addsub.sv
    src/alu_operators/b_shift.sv
    src/alu_operators/classify.sv
    src/alu_operators/conv.sv
    src/alu_operators/conv_rounder.sv
    src/alu_operators/divsqrt/coeff.sv
    src/alu_operators/divsqrt/compensator.sv
    src/alu_operators/divsqrt/corr_ctrl.sv
    src/alu_operators/divsqrt/corr_state.sv
    src/alu_operators/divsqrt/corrector.sv
    src/alu_operators/divsqrt/csa.sv
    src/alu_operators/divsqrt/dadda58.sv
    src/alu_operators/divsqrt/den_mul.sv
    src/alu_operators/divsqrt/divsqrt.sv
    src/alu_operators/divsqrt/divsqrt_exp.sv
    src/alu_operators/divsqrt/divsqrt_lut.sv
    src/alu_operators/divsqrt/divsqrt_norm.sv
    src/alu_operators/divsqrt/divsqrt_special_op.sv
    src/alu_operators/divsqrt/divsqrt_state.sv
    src/alu_operators/divsqrt/grs_encode.sv
    src/alu_operators/divsqrt/iterator.sv
    src/alu_operators/divsqrt/nonmul_comp.sv
    src/alu_operators/divsqrt/num_mul.sv
    src/alu_operators/divsqrt/sqrt_ctrl.sv
    src/alu_operators/divsqrt/uni_divsqrt.sv
    src/alu_operators/fa.sv
    src/alu_operators/fma_pipe/dadda.sv
    src/alu_operators/fma_pipe/fma_addsign.sv
    src/alu_operators/fma_pipe/fma_align.sv
    src/alu_operators/fma_pipe/fma_format_addsub.sv
    src/alu_operators/fma_pipe/fma_mulsign.sv
    src/alu_operators/fma_pipe/fma_norm.sv
    src/alu_operators/fma_pipe/fma_round.sv
    src/alu_operators/fma_pipe/fma_valid_op.sv
    src/alu_operators/fma_pipe/mod_mul.sv
    src/alu_operators/fp_addsub_sign.sv
    src/alu_operators/fp_classify.sv
    src/alu_operators/fp_comp.sv
    src/alu_operators/ha.sv
    src/alu_operators/kogge.sv
    src/alu_operators/leadzero.sv
    src/alu_operators/logic_op.sv
    src/alu_operators/magcomp.sv
    src/alu_operators/op_grp3.sv
    src/alu_operators/rounder.sv
    src/alu_operators/sign_inj.sv
    src/alu_operators/uni_fma.sv
    src/alu_operators/uni_fpcomp.sv
    src/control/cntr/zicntr.sv
    src/control/csr.sv
    src/control/csr/csr_decoder.sv
    src/control/csr/csr_float.sv
    src/control/csr/csr_mcause.sv
    src/control/csr/csr_mcounterinhibit.sv
    src/control/csr/csr_mepc.sv
    src/control/csr/csr_mie.sv
    src/control/csr/csr_mip.sv
    src/control/csr/csr_mscratch.sv
    src/control/csr/csr_mstatus.sv
    src/control/csr/csr_mstatush.sv
    src/control/csr/csr_mtval.sv
    src/control/csr/csr_mtvec.sv
    src/control/csr/mstatus/csr_mstatus_fs.sv
    src/control/csr/mstatus/csr_mstatus_mie.sv
    src/control/csr/mstatus/csr_mstatus_mpie.sv
    src/control/csr/mstatus/csr_mstatus_mpp.sv
    src/control/decode/control.sv
    src/control/hazard_unit.sv
    src/control/pma_check.sv
    src/control/trap_handler.sv
    src/datapath/decode/decode_obuffer.sv
    src/datapath/decode/extend.sv
    src/datapath/decode/regfile.sv
    src/datapath/decode/splitter.sv
    src/datapath/execute/alu_top.sv
    src/datapath/execute/execute_obuffer.sv
    src/datapath/fetch/fetch_block.sv
    src/datapath/fetch/fetch_obuffer.sv
    src/datapath/fetch/inst_cache.sv
    src/datapath/fetch/program_counter.sv
    src/datapath/forwarding_unit.sv
    src/datapath/memory/memory_obuffer.sv
    src/datapath/mux2.sv
    src/datapath/mux4.sv
    src/non_isa/memory_unit/axi_burst_cntr.sv
    src/non_isa/memory_unit/axi_read_block/axi_read_addr_ch.sv
    src/non_isa/memory_unit/axi_read_block/axi_read_data_ch.sv
    src/non_isa/memory_unit/axi_read_block/axi_read_state.sv
    src/non_isa/memory_unit/axi_read_block/axi_read_status.sv
    src/non_isa/memory_unit/axi_read_block/axi_read_top.sv
    src/non_isa/memory_unit/axi_write_block/axi_write_addr_ch.sv
    src/non_isa/memory_unit/axi_write_block/axi_write_data_ch.sv
    src/non_isa/memory_unit/axi_write_block/axi_write_state.sv
    src/non_isa/memory_unit/axi_write_block/axi_write_status.sv
    src/non_isa/memory_unit/axi_write_block/axi_write_top.sv
    src/non_isa/memory_unit/load_buffer.sv
    src/non_isa/memory_unit/memory_unit.sv
    src/non_isa/memory_unit/store_buffer.sv
    src/riscv_core.sv
    src/stages/decode_top.sv
    src/stages/execute_top.sv
    src/stages/fetch_top.sv
    src/stages/memory_top.sv
    src/stages/writeback_top.sv
    src/alu_operators/past_designs/normalizer.sv
}
set tests {
    tb/tb_trap_handler.sv
    tb/core/axi_memory.sv
    tb/core/tb_core_timer.sv
    tb/core/core_timer.mem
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
    set source_paths {}
    set test_paths   {}
    foreach f $sources { lappend source_paths [file join $repo $f] }
    foreach f $tests   { lappend test_paths   [file join $repo $f] }
    add_files -norecurse -fileset sources_1 $source_paths
    add_files -norecurse -fileset sim_1     $test_paths
}

set_property top riscv_core [get_filesets sources_1]
set_property -name {xsim.simulate.runtime} -value {0ns} -objects [get_filesets sim_1]

foreach test {tb_trap_handler tb_core_timer} {
    set_property top $test [get_filesets sim_1]
    update_compile_order -fileset sim_1
    launch_simulation
    run all
    if {$test eq "tb_trap_handler"} { close_sim }
    set log [file join $proj riscv_core_sim.sim sim_1 behav xsim simulate.log]
    if {[file exists $log]} { file copy -force $log [file join $proj $test.log] }
}
puts "Done. The logs are in $proj"
