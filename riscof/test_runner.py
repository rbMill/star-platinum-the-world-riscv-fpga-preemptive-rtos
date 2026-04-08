import os
import subprocess
import logging
import re
import cocotb
from cocotb_tools.runner import get_runner
import argparse

logger = logging.getLogger()

def questa_runner():

    test_name = os.getenv("TEST_NAME", "add-01.S")
    extension = os.getenv("EXT", "I")
    gui_mode = int(os.getenv("GUI", "0"))

    runner = get_runner("questa")

    sources_dir = os.getenv("SOURCE_DIR")
    include_dir = os.getenv("INCLUDE_DIR")

    elf_path = include_dir + f"riscof_work/{extension}/src/{test_name}/dut/my.elf"
    bin_path = include_dir + f"test_run/{test_name}.bin"
    sig_file = include_dir + "/test_run/add.log"

    nm_result = subprocess.run(["riscv64-unknown-elf-nm", "-g", elf_path], capture_output=True, text=True)

    if (nm_result.returncode):
        logger.error(nm_result.stderr)
        SystemExit(1)

    start_signature = re.search(r"[A-Fa-f0-9]+(?=.*begin_signature)", nm_result.stdout).group()
    end_signature = re.search(r"[A-Fa-f0-9]+(?=.*end_signature)", nm_result.stdout).group()

    sources = [
        sources_dir + file for file in (
            "/../include/typedefs.sv",
            "/../include/param.sv",
            "/interface/axi_interface.sv",
            "/non_isa/memory_unit/axi_read_block/axi_read_typedef.sv",
            "/non_isa/memory_unit/axi_read_block/axi_read_comb.sv",
            "/non_isa/memory_unit/axi_read_block/axi_read_fsm.sv", 
            "/non_isa/memory_unit/axi_read_block/axi_read_top.sv",
            "/non_isa/memory_unit/axi_write_block/axi_write_typedef.sv",
            "/non_isa/memory_unit/axi_write_block/axi_write_comb.sv",
            "/non_isa/memory_unit/axi_write_block/axi_write_fsm.sv",
            "/non_isa/memory_unit/axi_write_block/axi_write_top.sv",
            "/non_isa/memory_unit/load_buffer.sv", 
            "/non_isa/memory_unit/store_buffer.sv", 
            "/non_isa/memory_unit/memory_unit.sv",
            "/datapath/mux2.sv",
            "/datapath/mux4.sv",
            "/control/csr/mstatus/csr_mstatus_fs.sv",
            "/control/csr/mstatus/csr_mstatus_mie.sv",
            "/control/csr/mstatus/csr_mstatus_mpie.sv",
            "/control/csr/mstatus/csr_mstatus_mpp.sv",
            "/control/csr/csr_mstatus.sv",
            "/control/csr/csr_mstatush.sv",
            "/control/csr/csr_mcause.sv",
            "/control/csr/csr_mtvec.sv",
            "/control/csr/csr_mtval.sv",
            "/control/csr/csr_mepc.sv",
            "/control/csr/csr_mie.sv",
            "/control/csr/csr_mip.sv",
            "/control/csr/csr_mscratch.sv",
            "/control/csr/csr_float.sv",
            "/control/csr/csr_decoder.sv",
            "/control/decode/control.sv", 
            "/control/hazard_unit.sv",
            "/control/trap_handler.sv",
            "/control/csr.sv",

            "/alu_operators/ha.sv",
            "/alu_operators/fa.sv",
            "/alu_operators/fp_addsub_sign.sv",

            "/alu_operators/kogge.sv",
            "/alu_operators/addsub.sv",
            "/alu_operators/b_shift.sv",
            "/alu_operators/magcomp.sv",

            "/alu_operators/leadzero.sv",

            "/alu_operators/fma_pipe/dadda.sv",
            "/alu_operators/fma_pipe/mod_mul.sv",
            "/alu_operators/fma_pipe/fma_addsign.sv",
            "/alu_operators/fma_pipe/fma_align.sv",
            "/alu_operators/fma_pipe/fma_format_addsub.sv",
            "/alu_operators/fma_pipe/fma_input_prep.sv",
            "/alu_operators/fma_pipe/fma_mulsign.sv",
            "/alu_operators/fma_pipe/fma_norm.sv",
            "/alu_operators/fma_pipe/fma_valid_op.sv",
            "/alu_operators/rounder.sv",

            "/alu_operators/divsqrt/coeff.sv",
            "/alu_operators/divsqrt/compensator.sv",
            "/alu_operators/divsqrt/corr_ctrl.sv",
            "/alu_operators/divsqrt/corr_state.sv",
            "/alu_operators/divsqrt/corrector.sv",
            "/alu_operators/divsqrt/csa.sv",
            "/alu_operators/divsqrt/dadda58.sv",
            "/alu_operators/divsqrt/den_mul.sv",
            "/alu_operators/divsqrt/divsqrt_exp.sv",
            "/alu_operators/divsqrt/divsqrt_lut.sv",
            "/alu_operators/divsqrt/divsqrt_norm.sv",
            "/alu_operators/divsqrt/divsqrt_special_op.sv",
            "/alu_operators/divsqrt/divsqrt_state.sv",
            "/alu_operators/divsqrt/divsqrt.sv",
            "/alu_operators/divsqrt/grs_encode.sv",
            "/alu_operators/divsqrt/iterator.sv",
            "/alu_operators/divsqrt/mod_rounder.sv",
            "/alu_operators/divsqrt/nonmul_comp.sv",
            "/alu_operators/divsqrt/num_mul.sv",
            "/alu_operators/divsqrt/uni_divsqrt.sv",
            "/alu_operators/divsqrt/wallace58.sv",

            "/alu_operators/uni_fma.sv",
            "/alu_operators/logic_op.sv",
            "/alu_operators/output_store.sv",
            "/alu_operators/uni_divsqrt.sv",

            "/alu_operators/conv.sv",
            "/alu_operators/conv_rounder.sv",
            "/alu_operators/past_designs/normalizer.sv",
            "/alu_operators/sign_inj.sv",
            "/alu_operators/fp_classify.sv",
            "/alu_operators/classify.sv",
            "/alu_operators/uni_fpcomp.sv",
            "/alu_operators/fp_comp.sv",
            "/alu_operators/op_grp3.sv",

            "/datapath/forwarding_unit.sv",
            "/datapath/fetch/fetch_obuffer.sv", 
            "/datapath/fetch/program_counter.sv",
            "/datapath/fetch/fetch_block.sv",
            "/stages/fetch_top.sv",
            "/datapath/decode/splitter.sv", 
            "/datapath/decode/extend.sv", 
            "/datapath/decode/regfile.sv", 
            "/datapath/decode/decode_obuffer.sv", 
            "/stages/decode_top.sv",  
            "/datapath/execute/alu_top.sv", 
            "/datapath/execute/execute_obuffer.sv", 
            "/stages/execute_top.sv",
            "/datapath/memory/memory_obuffer.sv", 
            "/stages/memory_top.sv",
            "/stages/writeback_top.sv",
            "/riscv_core.sv", 
            "/core_wrapper.sv",
            "/verilator_wrapper.sv"
        )
    ]
    
    runner.build(
        sources=sources, 
        includes=[include_dir],
        hdl_toplevel="core_wrapper",
        build_dir=include_dir+"/test_run",
        waves=False,
        clean=True,
        always=True
        )

    subprocess.run(["riscv64-unknown-elf-objcopy", "-O", "binary", elf_path, bin_path])

    runner.test(
        gui=gui_mode,
        build_dir=include_dir+"/test_run",
        hdl_toplevel="core_wrapper",
        test_module="dut.core_test",
        test_args=["-l", include_dir+"/test_run/sim.log", "-suppress", "14408", "-suppress", "16154"],
        extra_env={
            "MEMFILE": bin_path,
            "START_SIGNATURE": start_signature,
            "END_SIGNATURE": end_signature,
            "SIG_FILE": sig_file
            }
        )


def verilator_runner(bin_path: str):

    runner = get_runner("verilator")

    sources_dir = os.getenv("SOURCE_DIR", "../src")
    include_dir = os.getenv("INCLUDE_DIR", "..")

    nm_result = subprocess.run(["riscv64-unknown-elf-nm", "-g", bin_path], capture_output=True, text=True)

    if (nm_result.returncode):
        logger.error(nm_result.stderr)
        SystemExit(1)

    start_signature = re.search(r"[A-Fa-f0-9]+(?=.*begin_signature)", nm_result.stdout).group()
    end_signature = re.search(r"[A-Fa-f0-9]+(?=.*end_signature)", nm_result.stdout).group()

    sources = [
        sources_dir + file for file in (
            "/../include/typedefs.sv",
            "/../include/param.sv",
            "/interface/axi_interface.sv",
            "/non_isa/memory_unit/axi_read_block/axi_read_typedef.sv",
            "/non_isa/memory_unit/axi_read_block/axi_read_comb.sv",
            "/non_isa/memory_unit/axi_read_block/axi_read_fsm.sv", 
            "/non_isa/memory_unit/axi_read_block/axi_read_top.sv",
            "/non_isa/memory_unit/axi_write_block/axi_write_typedef.sv",
            "/non_isa/memory_unit/axi_write_block/axi_write_comb.sv",
            "/non_isa/memory_unit/axi_write_block/axi_write_fsm.sv",
            "/non_isa/memory_unit/axi_write_block/axi_write_top.sv",
            "/non_isa/memory_unit/load_buffer.sv", 
            "/non_isa/memory_unit/store_buffer.sv", 
            "/non_isa/memory_unit/memory_unit.sv",
            "/datapath/mux2.sv",
            "/datapath/mux4.sv",
            "/control/csr/mstatus/csr_mstatus_fs.sv",
            "/control/csr/mstatus/csr_mstatus_mie.sv",
            "/control/csr/mstatus/csr_mstatus_mpie.sv",
            "/control/csr/mstatus/csr_mstatus_mpp.sv",
            "/control/csr/csr_mstatus.sv",
            "/control/csr/csr_mstatush.sv",
            "/control/csr/csr_mcause.sv",
            "/control/csr/csr_mtvec.sv",
            "/control/csr/csr_mtval.sv",
            "/control/csr/csr_mepc.sv",
            "/control/csr/csr_mie.sv",
            "/control/csr/csr_mip.sv",
            "/control/csr/csr_mscratch.sv",
            "/control/csr/csr_float.sv",
            "/control/csr/csr_decoder.sv",
            "/control/decode/control.sv", 
            "/control/hazard_unit.sv",
            "/control/trap_handler.sv",
            "/control/csr.sv",

            "/alu_operators/ha.sv",
            "/alu_operators/fa.sv",
            "/alu_operators/fp_addsub_sign.sv",

            "/alu_operators/kogge.sv",
            "/alu_operators/addsub.sv",
            "/alu_operators/b_shift.sv",
            "/alu_operators/magcomp.sv",

            "/alu_operators/leadzero.sv",

            "/alu_operators/fma_pipe/dadda.sv",
            "/alu_operators/fma_pipe/mod_mul.sv",
            "/alu_operators/fma_pipe/fma_addsign.sv",
            "/alu_operators/fma_pipe/fma_align.sv",
            "/alu_operators/fma_pipe/fma_format_addsub.sv",
            "/alu_operators/fma_pipe/fma_input_prep.sv",
            "/alu_operators/fma_pipe/fma_mulsign.sv",
            "/alu_operators/fma_pipe/fma_norm.sv",
            "/alu_operators/fma_pipe/fma_valid_op.sv",
            "/alu_operators/rounder.sv",

            "/alu_operators/divsqrt/coeff.sv",
            "/alu_operators/divsqrt/compensator.sv",
            "/alu_operators/divsqrt/corr_ctrl.sv",
            "/alu_operators/divsqrt/corr_state.sv",
            "/alu_operators/divsqrt/corrector.sv",
            "/alu_operators/divsqrt/csa.sv",
            "/alu_operators/divsqrt/dadda58.sv",
            "/alu_operators/divsqrt/den_mul.sv",
            "/alu_operators/divsqrt/divsqrt_exp.sv",
            "/alu_operators/divsqrt/divsqrt_lut.sv",
            "/alu_operators/divsqrt/divsqrt_norm.sv",
            "/alu_operators/divsqrt/divsqrt_special_op.sv",
            "/alu_operators/divsqrt/divsqrt_state.sv",
            "/alu_operators/divsqrt/divsqrt.sv",
            "/alu_operators/divsqrt/grs_encode.sv",
            "/alu_operators/divsqrt/iterator.sv",
            "/alu_operators/divsqrt/mod_rounder.sv",
            "/alu_operators/divsqrt/nonmul_comp.sv",
            "/alu_operators/divsqrt/num_mul.sv",
            "/alu_operators/divsqrt/uni_divsqrt.sv",
            "/alu_operators/divsqrt/wallace58.sv",

            "/alu_operators/uni_fma.sv",
            "/alu_operators/logic_op.sv",
            "/alu_operators/output_store.sv",

            "/alu_operators/conv.sv",
            "/alu_operators/conv_rounder.sv",
            "/alu_operators/past_designs/normalizer.sv",
            "/alu_operators/sign_inj.sv",
            "/alu_operators/fp_classify.sv",
            "/alu_operators/classify.sv",
            "/alu_operators/uni_fpcomp.sv",
            "/alu_operators/fp_comp.sv",
            "/alu_operators/op_grp3.sv",

            "/datapath/forwarding_unit.sv",
            "/datapath/fetch/fetch_obuffer.sv", 
            "/datapath/fetch/program_counter.sv",
            "/datapath/fetch/fetch_block.sv",
            "/stages/fetch_top.sv",
            "/datapath/decode/splitter.sv", 
            "/datapath/decode/extend.sv", 
            "/datapath/decode/regfile.sv", 
            "/datapath/decode/decode_obuffer.sv", 
            "/stages/decode_top.sv",  
            "/datapath/execute/alu_top.sv", 
            "/datapath/execute/execute_obuffer.sv", 
            "/stages/execute_top.sv",
            "/datapath/memory/memory_obuffer.sv", 
            "/stages/memory_top.sv",
            "/stages/writeback_top.sv",
            "/riscv_core.sv", 
            "/core_wrapper.sv",
            "/verilator_wrapper.sv"
        )
    ]
    

    runner.build(
        sources=sources,
        includes=[include_dir],
        hdl_toplevel="verilator_wrapper",
        build_dir=include_dir + "/test_run",
        build_args=[
            "--timing",
            "--trace",
            "--trace-vcd",
            "-sv",
            "--build",
            "-j", "8",
            "--flatten",
            "-O2",
            "--x-assign", "unique",
            "--x-initial", "unique",
            "--Wno-timescalemod",
            "--Wno-widthtrunc",
            "--Wno-widthexpand",
            "--Wno-pinmissing",
            "--Wno-unoptflat"
        ],
        clean=False,
        waves=False,
        always=False
    )

    subprocess.run([
        "riscv64-unknown-elf-objcopy", "-O", "binary", bin_path, include_dir + "/test_run/main.bin"
    ])

    runner.test(
        test_module="dut.core_test",
        hdl_toplevel="verilator_wrapper",
        extra_env={
            "COCOTB_LOG_LEVEL": "INFO",
            "MEMFILE": include_dir + "/test_run/main.bin",
            "START_SIGNATURE": start_signature,
            "END_SIGNATURE": end_signature,
            "SIG_FILE": include_dir + "/test_run/main.signature"
            }
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="SystemVerilog Test Runner")

    parser.add_argument("file", help="Test program to run")

    args = parser.parse_args()

    if args.file is None:
        print("Missing file argument")
        exit(1)

    verilator_runner(args.file)
