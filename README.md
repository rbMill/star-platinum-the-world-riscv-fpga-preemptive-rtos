# Timer-Driven Preemptive Multitasking on RISC-V

*Project codename: Star Platinum. The timer stops a running program, another one takes its turn, and the first continues as if nothing happened.*

A RISC-V processor on an FPGA that switches between running programs by itself, using a hardware timer and a small kernel. This is an undergraduate capstone project of the BS Electronics Engineering program, Batangas State University, The National Engineering University (Alangilan).

> **Status: early development.** The complete system has not been built or measured yet. See [Current status](#current-status) for what is proven.

## The problem

The processor we start from runs one program at a time. It has no way to pause that program, let another one run, and return to the first. Every operating system depends on this ability.

## What this project adds

1. **Timer interrupt.** Connect the existing, unused timer so that it can interrupt a running program.
2. **Minimal kernel.** Save and restore each process, take turns using round-robin scheduling, and create and end processes.
3. **UART shell.** Show the running processes by ID and control them from a text terminal.
4. **Measurements.** Interrupt latency, context-switch overhead, scheduling jitter, FPGA resources, power and maximum frequency.

## Why it matters

- **For learning:** students can follow one timer interrupt from the hardware signal to the next running program.
- **For design:** the measurements will show what preemptive multitasking costs on a small FPGA processor.
- **For local research:** the work continues a processor designed at the same university and keeps its design open to inspection.

## Scope

| Included | Not included |
| --- | --- |
| One RV32G core in machine mode | Multicore processing |
| Timer interrupt and context switching | Virtual memory |
| Round-robin scheduling | A graphical interface |
| Creating, listing and ending processes | Linux or networking |
| Text shell over UART | A guarantee of hard real-time deadlines |

The exact minimum operating system is awaiting written approval from the project adviser.

## Current status

| Item | State | Evidence |
| --- | --- | --- |
| Original core passes RISCOF | Reported by the original authors: 1,115 passed, 0 failed | [Report](riscof/reports/all_report.html) in the inherited files. Not yet repeated by us |
| Timer-pending bit clears correctly | Failed in the inherited code. **Fixed**, and passes the block test in simulation | [Before and after in Vivado](results/2026-12-28_mip_pending_bit_vivado), [first finding in Verilator](results/2026-12-28_mip_pending_bit) |
| Logic and shift block (`logic_op`) gives correct results | **Proven** in simulation: 12,057 checks, 0 errors | [Vivado](results/2026-12-28_logic_op_vivado) |
| Original core runs in our simulation | Planned | |
| Core fits and meets timing on our board | Planned | |
| Timer interrupt and return | Failed in the inherited code. **Fixed**, and passes on the full core in Verilator. In Vivado, the block test passes and the full core must be run again after a cache fix. The timer block is not connected yet | [Fixes and logs](results/2026-12-28_timer_interrupt_fixes), [Vivado](results/2026-12-28_timer_interrupt_vivado) |
| Atomics, FP flags, illegal instructions, user mode | Failed in the inherited code. **Fixed**, and passes in Verilator and Icarus. Not yet run in Vivado | [Fixes and logs](results/2026-12-29_core_fixes) |
| Process switching | Planned | |
| UART shell | Planned | |

An item becomes **Proven** only when its log, report or video is linked here.

## Hardware and tools

| Part | Used for | State |
| --- | --- | --- |
| MicroPhase A7-Lite with AMD Artix-7 XC7A200T | Target board | Available |
| On-board 50 MHz clock, two LEDs, two keys and a reset key | First tests on the board | Not yet used |
| On-board CH340 USB-UART | Text shell from a computer | Planned |
| On-board DDR3 (MT41K256M16, 4 Gbit) | Possible main memory | Not yet decided |
| 52Pi 10.1-inch HDMI screen | Possible text display | Planned |
| Goojodoq Bluetooth keyboard | Possible input, through a separate bridge | Planned |

| Tool | Used for |
| --- | --- |
| Vivado 2025.2 | Simulation, synthesis, implementation and on-board debugging |
| Verilator, Icarus Verilog | Simulation |
| RISCOF with Spike | RISC-V compliance tests |
| RISC-V GNU Toolchain, QEMU | Building and trying the kernel |

## Vivado project settings

| Setting | Value |
| --- | --- |
| Project type | RTL Project |
| Project part | `xc7a200tfbg484-2` |
| Simulator | Vivado Simulator (XSim) |
| Project folder | Outside this repository, because Vivado output is not committed |
| Adding sources | Add the files from your clone and leave **Copy sources into project** unticked, so that edits reach Git |
| Running a test | Set the testbench as the simulation top, run behavioral simulation, then use **Run All** |

### Pin constraints

These pins appear in both the [board manual](https://fpga-docs.microphase.cn/en/latest/DEV_BOARD/A7-LITE/A7-Lite_Reference_Manual.html) and the community constraints file. They have not been tested on our board yet.

| Signal | Pin |
| --- | --- |
| 50 MHz clock | J19 |
| LED1, LED2 | M18, N18 |
| KEY1, KEY2 | AA1, W1 |
| UART_TX, UART_RX | V2, U2 |

For the other pins we refer to [aleiei/A7-LITE-xdc](https://github.com/aleiei/A7-LITE-xdc) by Alessandro Orlando (AGPL-3.0-or-later). The file is not copied into this repository. Its author advises checking the 200T board against the schematic. Our copy also assigns pin L20 to both `HDMI1_CLK_N` and `ETH_nRST`, so check HDMI and Ethernet before using them.

## Folders

The project has three parts. The [system map](docs/boards) shows how they fit together, with one page and one diagram per block.

| Part | Inherited code, stays in place | New code |
| --- | --- | --- |
| [**Hardware**](docs/boards/hardware) | [`src/`](src), [`include/`](include). We edit these files in place | [`rtl/`](rtl) |
| [**Kernel**](docs/boards/kernel) | None | [`sw/kernel/`](sw/kernel), including the boot code |
| [**Programs**](docs/boards/programs) | None | [`sw/programs/`](sw/programs): shell and demo programs |

These folders support all three parts:

| Folder | Contents |
| --- | --- |
| [`results/`](results) | Master checklist, and the logs that prove each claim |
| [`docs/`](docs) | System map, resources, media, defense plan and the [original README](docs/ORIGINAL_README.md) |
| [`tb/`](tb) | Our testbenches |
| [`fpga/`](fpga) | Vivado scripts and pin constraints |
| `test/`, `riscof/`, `benchmarks/`, `alu_sim/`, `cvfpu/` | Inherited tests, benchmarks and floating-point unit |

## Built on earlier work

This repository continues the original authors' Git history. The tag `baseline-v0` marks the last commit we inherited (`e7db288`, 1 July 2026). Everything after that tag is the work of this team. To list our changes to the inherited processor:

```
git diff baseline-v0 -- src include
```

## Credits

This project continues, with the authors' permission, the RV32G processor of Dimayuga, Ilao, Manalo and Montenegro (2026): [purrt7571/rv32modharvard](https://github.com/purrt7571/rv32modharvard). Third-party parts are listed in [NOTICE.md](NOTICE.md).

**Team:** Brenzzell C. Carenan, Hazel P. De Torres, Rei Benedict L. Millano, Precious Lorraine G. Pedrosa

AI tools assisted with some drafts, tests and documentation. The team reviews the work and is responsible for it.

## License

No license has been chosen yet. Until one is added, please ask before reusing this work.
