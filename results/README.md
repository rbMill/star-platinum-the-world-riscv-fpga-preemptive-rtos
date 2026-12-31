# Master checklist

Every claim of this project, with its proof. Simulation and board are marked separately, because passing one does not prove the other.

| Mark | Meaning |
| --- | --- |
| ✅ | Passed. A team member ran it, and the log is linked |
| 🟡 | Partly. It passed in an AI-assisted run that a team member must repeat, or it passed in one tool and not in another |
| ❌ | Failed |
| ⬜ | Not run |

## Hardware

| Test | Simulation | Board | Evidence |
| --- | :---: | :---: | --- |
| Logic and shift unit (`logic_op`) | ✅ | ⬜ | [Vivado](2026-12-28_logic_op_vivado): 12,057 checks, 0 errors |
| Timer-pending bit (`csr_mip`) | ✅ | ⬜ | [Vivado](2026-12-28_mip_pending_bit_vivado): 3 of 3 checks pass after the fix |
| Trap handler block | 🟡 | ⬜ | [Verilator and Icarus](2026-12-28_timer_interrupt_fixes): 28 checks, 0 errors. Vivado log not merged yet, see below |
| Timer interrupt on the full core | 🟡 | ⬜ | [Verilator](2026-12-28_timer_interrupt_fixes): 1,026 runs, 0 wrong. **The first Vivado run failed**, see below |
| Other ALU units | ⬜ | ⬜ | |
| Timer block (CLINT) | ⬜ | ⬜ | |
| Timer connected to the core | ⬜ | ⬜ | |
| Memory on our board | ⬜ | ⬜ | |
| UART sends and receives | ⬜ | ⬜ | |
| RISCOF compliance, repeated by us | ⬜ | ⬜ | The original authors reported [1,115 passed](../riscof/reports/all_report.html) |

## Kernel

| Test | Simulation | Board | Evidence |
| --- | :---: | :---: | --- |
| Boot code starts the first process | ⬜ | ⬜ | |
| Registers are the same after a switch | ⬜ | ⬜ | |
| Processes take turns in order | ⬜ | ⬜ | |
| A process can be created and ended | ⬜ | ⬜ | |

## Programs

| Test | Simulation | Board | Evidence |
| --- | :---: | :---: | --- |
| Shell reads a command and answers | ⬜ | ⬜ | |
| Shell lists processes by ID | ⬜ | ⬜ | |
| Shell starts and ends a process | ⬜ | ⬜ | |
| Demo programs run together with correct results | ⬜ | ⬜ | |

## Vivado build

| Check | Result | Evidence |
| --- | :---: | --- |
| Synthesis finishes without errors | ⬜ | |
| The design fits the XC7A200T | ⬜ | |
| Timing is met at the chosen clock | ⬜ | |

## Measurements

| Measurement | Unit | Value |
| --- | --- | --- |
| Interrupt latency | Clock cycles | Not measured |
| Context-switch time | Clock cycles | Not measured |
| Scheduling jitter | Clock cycles | Not measured |
| FPGA resources | LUT, FF, BRAM, DSP | Not measured |
| Power | W | Not measured |
| Maximum frequency | MHz | Not measured |

## Bugs found in the inherited code

| Bug | Before | After |
| --- | --- | --- |
| The timer-pending bit never cleared | [1 of 3 checks failed](2026-12-28_mip_pending_bit_vivado/before.log) | [All 3 passed](2026-12-28_mip_pending_bit_vivado/after.log), in Vivado |
| Interrupts saved the wrong cause and address | [8 of 24 checks failed](2026-12-28_trap_handler_inherited) | [28 of 28 passed](2026-12-28_timer_interrupt_fixes), in Verilator and Icarus |
| Interrupted programs gave wrong results | [969 of 1,026 runs wrong](2026-12-28_timer_interrupt_fixes) | [0 of 1,026 wrong](2026-12-28_timer_interrupt_fixes), in Verilator |

## Waiting to be merged

[Pull request #5](https://github.com/rbMill/star-platinum-the-world-riscv-fpga-preemptive-rtos/pull/5) holds the log of the first Vivado run, a proposed fix for its failure, and more core fixes. Its results are not counted above. After it is merged, update the hardware table.

## Add a result

1. Make a folder named `YYYY-MM-DD_test_name`.
2. Add the log and a short README: what was tested, the commit, the tool version and the result. Save failures too.
3. Change the mark here, and link the folder.
4. Update the block's page in [`docs/boards/`](../docs/boards).
