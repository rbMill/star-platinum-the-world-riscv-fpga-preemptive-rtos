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
| Timer-pending bit clears correctly | **Fails in the inherited code** | [`results/2026-12-28_mip_pending_bit`](results/2026-12-28_mip_pending_bit) |
| Original core runs in our simulation | Planned | |
| Core fits and meets timing on our board | Planned | |
| Timer interrupt and return | Planned | |
| Process switching | Planned | |
| UART shell | Planned | |

An item becomes **Proven** only when its log, report or video is linked here.

## Hardware and tools

| Part | Used for |
| --- | --- |
| MicroPhase A7-Lite, AMD Artix-7 XC7A200T | Target board |
| Vivado 2025.2 | Synthesis, implementation and on-board debugging |
| Verilator, Icarus Verilog | Simulation |
| RISCOF with Spike | RISC-V compliance tests |
| RISC-V GNU Toolchain, QEMU | Building and trying the kernel |

## Folders

| Folder | Contents |
| --- | --- |
| `src/`, `include/` | The inherited processor. We edit these files in place |
| `test/`, `riscof/`, `benchmarks/`, `alu_sim/`, `cvfpu/` | Inherited tests, benchmarks and floating-point unit |
| `rtl/` | New hardware written for this project |
| `sw/` | Kernel, shell and demonstration programs |
| `tb/` | Testbenches |
| `fpga/` | Vivado scripts and pin constraints |
| `docs/` | Diagrams, memory map, design decisions and the [original README](docs/ORIGINAL_README.md) |
| `results/` | Logs and reports that prove a claim, one folder per test |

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
