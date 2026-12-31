# Kernel

[System map](..) / **Kernel**

![Kernel board](board.drawio.svg)

**Purpose:** let several programs share one core. It keeps the state of each process, chooses which one runs, and gives programs access to the UART.

## Status

**Not started.** The board shows the plan. The minimum operating system is still waiting for the adviser's written approval.

| Part | Code | Simulation | Board |
| --- | --- | --- | --- |
| Boot code | Not started | Not run | Not run |
| [Timer handler](timer-handler) | Not started | Not run | Not run |
| [Scheduler](scheduler) | Not started | Not run | Not run |
| Process table and services | Not started | Not run | Not run |
| UART driver | Not started | Not run | Not run |

## Code

New code goes in [`sw/kernel/`](../../../sw/kernel). No kernel code was inherited.

Two inherited benchmark files are useful to read first: the startup code [`crt0.S`](../../../benchmarks/dhrystone/crt0.S) and the memory layout [`linker.ld`](../../../benchmarks/dhrystone/linker.ld).

## Not decided yet

- Where the kernel is stored and runs: on-chip memory only, or also DDR3
- The registers saved for each process, including floating-point registers or not
- The length of one quantum
- The largest number of processes

## Go deeper

[Timer handler](timer-handler), [Scheduler](scheduler)
