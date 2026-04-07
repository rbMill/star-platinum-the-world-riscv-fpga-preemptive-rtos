import cocotb
import os
import time
import struct
from cocotb.clock import Clock
from cocotb.triggers import Timer, FallingEdge, RisingEdge, with_timeout, SimTimeoutError, ReadOnly
from cocotbext.axi import AxiBus, AxiSlave, AddressSpace, SparseMemoryRegion


async def generate_clock(dut):
    
    c = Clock(dut.clock, 2, "ns")
    c.start(False)


async def reset_signal(dut):

    await FallingEdge(dut.clock)
    dut.reset_n.value = 0
    await FallingEdge(dut.clock)
    await RisingEdge(dut.clock)
    dut.reset_n.value = 1
    

async def monitor_signal(signal):

    while True:
        await signal.value_change
        cocotb.log.info("%s: %s", signal._name, signal.value)


@cocotb.test(skip=False)                   
async def core_testbench(dut):

    SIGFILE_PATH = os.getenv("SIG_FILE", None)

    if SIGFILE_PATH is None:
        assert False

    SIGNATURE_FILE = open(SIGFILE_PATH, 'w+')

    try:
        MEMFILE = os.getenv("MEMFILE")
        SIM_TIME = int(os.getenv("SIM_TIME", "3000"))
        START_SIGNATURE = int(os.getenv("START_SIGNATURE"), base=16)
        END_SIGNATURE = int(os.getenv("END_SIGNATURE"), base=16)
        signature_length = (END_SIGNATURE - START_SIGNATURE) // 4

        with open(MEMFILE, "rb") as file:
            bin_data = file.read()
            bin_length = len(bin_data) // 4
            MEMDATA = struct.unpack("<" + "I"*bin_length, bin_data)

        cocotb.log.info(f"Starting test: {START_SIGNATURE: 09x}, {END_SIGNATURE: 09x}")

        address_space = AddressSpace(size=2**32)

        rom = SparseMemoryRegion(2**32)
        address_space.register_region(rom, 0x0000_0000)
        rom_pool = address_space.create_window_pool(0x0000_0000, 2**32)
        rom_pool.alloc_window(2**32)

        await rom_pool.write_dwords(address=0x0000_0000, data=MEMDATA)

        # cocotb.start_soon(monitor_signal(dut.s1_axi_wdata))
        # cocotb.start_soon(monitor_signal(dut.s1_axi_awaddr))

        slave0 = AxiSlave(AxiBus.from_prefix(dut, "s0_axi"), dut.clock, dut.reset_n, target=address_space, reset_active_level=False)
        slave1 = AxiSlave(AxiBus.from_prefix(dut, "s1_axi"), dut.clock, dut.reset_n, target=address_space, reset_active_level=False)
    
        await Timer(10, unit="ns")
        cocotb.start_soon(generate_clock(dut))
        cocotb.start_soon(reset_signal(dut))

        async def wait_for_halt(dut):
            while True:
                await dut.s1_axi_awvalid.value_change
                await ReadOnly()
                if int(dut.s1_axi_awvalid.value) and int(dut.s1_axi_awaddr.value) == 0xFFFFFFFF:
                    break
                    
        await with_timeout(wait_for_halt(dut=dut), SIM_TIME, "us")


    except SimTimeoutError:
        cocotb.log.error("Simulation halt condition did not trigger within reasonable time frame")
        assert False
    
    except ValueError:
        cocotb.log.error("wdata: %s", dut.s1_axi_wdata.value)
        assert False

    except KeyboardInterrupt:
        cocotb.log.warning("Received interrupt signal. Stopping simulation.")
        assert False

    finally:
        sig_data = await rom.read_dwords(START_SIGNATURE, signature_length)

        sig_str = "\n".join([f"{i:08x}" for i in sig_data])
        SIGNATURE_FILE.write(sig_str + "\n")
        SIGNATURE_FILE.close()


    
