# Processor core

[System map](../..) / [Hardware](..) / **Processor core**

![Processor core board](board.drawio.svg)

**Purpose:** fetch, decode and execute RV32G instructions in five stages, and take traps. A trap is a fault or an interrupt.

## Status

| | |
| --- | --- |
| Code | Inherited. Our team changed three files: [`csr_mip.sv`](../../../../src/control/csr/csr_mip.sv), [`trap_handler.sv`](../../../../src/control/trap_handler.sv), [`riscv_core.sv`](../../../../src/riscv_core.sv) |
| Simulation | **Partly passed.** The full core passes 1,026 interrupt runs in Verilator. It failed its first run in Vivado, even without interrupts. The log and a proposed fix are in [pull request #5](https://github.com/rbMill/star-platinum-the-world-riscv-fpga-preemptive-rtos/pull/5) |
| Compliance (RISCOF) | The original authors reported 1,115 passed and 0 failed: [report](../../../../riscof/reports/all_report.html). We have not repeated it |
| Board | Not run |

## Code

| Part | File |
| --- | --- |
| Whole core | [`riscv_core.sv`](../../../../src/riscv_core.sv) |
| Five stages | [`src/stages/`](../../../../src/stages) |
| Control registers (CSRs) | [`csr.sv`](../../../../src/control/csr.sv), [`csr/`](../../../../src/control/csr) |
| Trap handler | [`trap_handler.sv`](../../../../src/control/trap_handler.sv) |
| Hazard unit | [`hazard_unit.sv`](../../../../src/control/hazard_unit.sv) |
| Forwarding | [`forwarding_unit.sv`](../../../../src/datapath/forwarding_unit.sv) |
| Memory unit | [`memory_unit/`](../../../../src/non_isa/memory_unit) |

The original authors' detailed drawing is [`Microarchitecture_Base_Integer.svg`](../../../../Microarchitecture_Base_Integer.svg).

## Tests

| Test | Evidence |
| --- | --- |
| [`tb/core/`](../../../../tb/core): full core, interrupted at every clock | [Fixes and logs](../../../../results/2026-12-28_timer_interrupt_fixes) |

## Go deeper

[Interrupt path](interrupt-path), [ALU](alu), [Common parts](../../common-parts)
