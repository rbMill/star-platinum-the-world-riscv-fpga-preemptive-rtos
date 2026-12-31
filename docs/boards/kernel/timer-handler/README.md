# Timer handler

[System map](../..) / [Kernel](..) / **Timer handler**

![Timer handler board](board.drawio.svg)

**Purpose:** when the timer fires, save the running process and restore the next one. This is the context switch.

## Status

| | |
| --- | --- |
| Code | Not started. It will go in [`sw/kernel/`](../../../../sw/kernel) |
| Simulation | Not run |
| Board | Not run |

Steps 1 and 7 are done by the hardware: see the [interrupt path](../../hardware/processor-core/interrupt-path). Steps 2 to 6 are software.

## Why these steps

- **Save `mepc` too.** It holds the address where the process continues. Without it, the next interrupt overwrites that address.
- **Set the next alarm before returning.** The [timer](../../hardware/timer) output stays high until `mtimecmp` is moved forward.

## Not decided yet

- Whether floating-point registers are saved at every switch
- How the next alarm is calculated: from the old alarm value, or from the current time

## To measure

Interrupt latency and context-switch time, in clock cycles. Neither has been measured.
