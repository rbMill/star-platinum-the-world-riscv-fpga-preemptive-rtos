import os
import subprocess
import logging
import re
import multiprocessing

from datetime import datetime, timedelta
from functools import partial
from cocotb_tools.runner import get_runner, Runner

import riscof.utils as utils
from riscof.pluginTemplate import pluginTemplate
import riscof.constants as constants
from riscv_isac.isac import isac

logging.basicConfig(filename="run_cocotb.log")

logger = logging


def cocotb_run_test(runner: Runner, dutname: str, test_item):

    cocotb_log_level = os.getenv("COCOTB_LOG_LEVEL", "INFO")

    test_name, testentry = test_item
    logger.info("STARTING TEST %s", test_name)

    test_ext = re.search(r"[^/]*(?=/src)", test_name).group()
    test_case = re.search(r"[^/]*$", test_name).group()

    subprocess.run(["mkdir", "-p" , f"wave/{test_ext}"])

    work_dir = testentry['work_dir']

    sig_file = os.path.join(work_dir, dutname + ".signature")

    include_dir = os.getenv("INCLUDE_DIR", "..")
    elf_path = work_dir + '/my.elf'
    bin_path = work_dir + "/dut.bin"

    subprocess.run(["riscv64-unknown-elf-objcopy", "-O", "binary", elf_path, bin_path])

    nm_result = subprocess.run(["riscv64-unknown-elf-nm", "-g", elf_path], capture_output=True, text=True)

    if (nm_result.returncode):
        logger.error(nm_result.stderr)
        SystemExit(1)

    start_signature = re.search(r"[A-Fa-f0-9]+(?=.*begin_signature)", nm_result.stdout).group()
    end_signature = re.search(r"[A-Fa-f0-9]+(?=.*end_signature)", nm_result.stdout).group()
    # logger.info("Signature start address: %s", f"{start_signature: 09x}")
    # logger.info("Signature end address: %s", f"{end_signature: 09x}")
    
    start_time = datetime.now()

    runner.test(
        test_module="core_test",
        hdl_toplevel="verilator_wrapper",
        waves=False,
        # test_args=[
        #     "-l", work_dir + "/sim.log",
        #     "-wlf", f"../wave/{test_ext}/{test_case}/{test_case}.wlf",
        #     "-suppress", "14408",
        #     "-suppress", "16154"
        #     ],
        test_args=[
            f"+dumpfile={include_dir}/riscof/wave/{test_ext}/{test_case}.fst"
        ],
        extra_env={
            "COCOTB_LOG_LEVEL": cocotb_log_level,
            "MEMFILE": bin_path,
            "START_SIGNATURE": start_signature,
            "END_SIGNATURE": end_signature,
            "SIG_FILE": sig_file
            }
        )

    end_time = datetime.now()

    return test_case, end_time - start_time


class dut(pluginTemplate):
    __model__ = "rv32g"
    __version__ = "0.1.0"

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)

        config = kwargs.get('config')

        if config is None:
            logger.error("Config not available")
            raise SystemExit(1)
        
        self.dut_exe = get_runner("verilator")
        self.num_jobs = str(config['jobs'] if 'jobs' in config else 1)
        self.pluginpath = os.path.abspath(config['pluginpath'])

        self.isa_spec = os.path.abspath(config['ispec'])
        self.platform_spec = os.path.abspath(config['pspec'])

        if 'target_run' in config and config['target_run']=='0':
            self.target_run = False
        else:
            self.target_run = True


    def initialise(self, suite, work_dir, archtest_env):

        self.work_dir = work_dir
        self.suite_dir = suite

        self.compile_cmd = ['riscv{0}-unknown-elf-gcc']
        self.compile_args = [
            '-march={0}',
            '-static',
            '-mcmodel=medany',
            '-fvisibility=hidden',
            '-nostdlib',
            '-nostartfiles',
            '-mno-relax',
            '-Xlinker',
            '-g',
            '-T', self.pluginpath+'/env/link.ld',
            '-I', self.pluginpath+'/env/',
            '-I', archtest_env,
            '{1}',
            '-o', '{2}'
            ]
        

    def build(self, isa_yaml, platform_yaml):

        ispec = utils.load_yaml(isa_yaml)['hart0']

        self.xlen = ('64' if 64 in ispec['supported_xlen'] else '32')

        self.isa = 'rv' + self.xlen
        if "I" in ispec["ISA"]:
            self.isa += 'i'
        if "M" in ispec["ISA"]:
            self.isa += 'm'
        if "F" in ispec["ISA"]:
            self.isa += 'f'
        if "D" in ispec["ISA"]:
            self.isa += 'd'
        if "C" in ispec["ISA"]:
            self.isa += 'c'

        sources_dir = os.getenv("SOURCE_DIR", "../src")
        include_dir = os.getenv("INCLUDE_DIR", "..")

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
        

        self.dut_exe.build(
        sources=sources,
        includes=[include_dir],
        hdl_toplevel="verilator_wrapper",
        build_dir=include_dir + "/sim_build",
        build_args=[
            "--timing",
            "--trace-fst",
            "-sv",
            "--build",
            "-j", "4",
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
        clean=True,
        waves=False,
        always=True
    )

        self.compile_args = self.compile_args + ['-mabi='+('lp64' if 64 in ispec['supported_xlen'] else 'ilp32')]


    def runTests(self, testlist):

        if os.path.exists(self.work_dir+ "/Makefile." + self.name[:-1]):
            os.remove(self.work_dir+ "/Makefile." + self.name[:-1])

        make = utils.makeUtil(makefilePath=os.path.join(self.work_dir, "Makefile." + self.name[:-1]))
        make.makeCommand = 'make -k -j' + self.num_jobs

        CORE_COUNT = int(os.getenv("CORES", "8"))

        for testname in testlist:

            testentry = testlist[testname]
            test = testentry['test_path']
            test_dir = testentry['work_dir']
            elf = 'my.elf'

            # self.compile_args = self.compile_args 

            compile_cmd = [i.format('64') for i in self.compile_cmd]
            compile_args = [i.format(testentry['isa'].lower(), test, test_dir + '/' + elf) for i in self.compile_args] + ["-D" + i for i in testentry['macros']] + ["&>", f"{test_dir}/dut-build.log"]
            
            make.add_target(" ".join(compile_cmd + compile_args))

        make.execute_all(self.work_dir)

        sim_runner = partial(cocotb_run_test, self.dut_exe, self.name[:-1])

        with multiprocessing.Pool(processes=CORE_COUNT) as pool:
            for result, run_time in pool.imap_unordered(sim_runner, testlist.items()):
                
                minutes, seconds = divmod(run_time.total_seconds(), 60)
                hours, minutes = divmod(minutes, 60)

                logger.info(f"Test {result} done in {int(hours):d}h {int(minutes):d}m {seconds:.1f}s")

            

