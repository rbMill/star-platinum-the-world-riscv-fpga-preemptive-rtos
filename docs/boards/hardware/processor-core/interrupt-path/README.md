# Interrupt path

[System map](../../..) / [Hardware](../..) / [Processor core](..) / **Interrupt path**

![Interrupt path board](board.drawio.svg)

**Purpose:** stop the running program when the timer fires, and let it continue later as if nothing happened.

## Status

| Part | Code | Simulation | Board |
| --- | --- | --- | --- |
| Pending bit | Inherited, **fixed** | **Passed**, 3 checks in Vivado | Not run |
| Trap handler | Inherited, **fixed** | Partly: 28 checks pass in Verilator and Icarus. The Vivado log is waiting in [pull request #5](https://github.com/rbMill/star-platinum-the-world-riscv-fpga-preemptive-rtos/pull/5) | Not run |
| Whole path on the full core | Inherited, **fixed** | Partly: passes in Verilator, failed the first Vivado run | Not run |

In these tests, the testbench drives `timer_intr`. The real [timer](../../timer) is not connected yet.

## Step by step

| Step | What happens | File |
| --- | --- | --- |
| Pending bit | `mip` bit 7 follows `timer_intr` | [`csr_mip.sv`](../../../../../src/control/csr/csr_mip.sv) |
| Enabled? | `mie` bit 7 and `mstatus.MIE` must both be 1, and execute must hold a real instruction | [`csr_mie.sv`](../../../../../src/control/csr/csr_mie.sv), [`csr_mstatus_mie.sv`](../../../../../src/control/csr/mstatus/csr_mstatus_mie.sv) |
| Trap | The instruction in execute is cancelled. Its address is kept | [`trap_handler.sv`](../../../../../src/control/trap_handler.sv) |
| Save | `mcause` gets the reason, `mepc` gets the address, and interrupts turn off | [`csr_mcause.sv`](../../../../../src/control/csr/csr_mcause.sv), [`csr_mepc.sv`](../../../../../src/control/csr/csr_mepc.sv) |
| Jump | The PC goes to the address in `mtvec` | [`program_counter.sv`](../../../../../src/datapath/fetch/program_counter.sv) |
| Handler | The [timer handler](../../../kernel/timer-handler) runs. Not written yet | |
| `mret` | The PC goes back to `mepc`, and interrupts turn on again | [`program_counter.sv`](../../../../../src/datapath/fetch/program_counter.sv) |

## Tests

| Testbench | Evidence |
| --- | --- |
| [`tb_csr_mip.sv`](../../../../../tb/tb_csr_mip.sv) | [Before and after in Vivado](../../../../../results/2026-12-28_mip_pending_bit_vivado), [first finding](../../../../../results/2026-12-28_mip_pending_bit) |
| [`tb_trap_handler.sv`](../../../../../tb/tb_trap_handler.sv) | [Inherited code fails](../../../../../results/2026-12-28_trap_handler_inherited), [fixed code passes](../../../../../results/2026-12-28_timer_interrupt_fixes) |
| [`tb_core_timer.sv`](../../../../../tb/core/tb_core_timer.sv) | [969 wrong runs before, 0 after](../../../../../results/2026-12-28_timer_interrupt_fixes) |
