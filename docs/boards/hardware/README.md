# Hardware

[System map](..) / **Hardware**

![Hardware board](board.drawio.svg)

**Purpose:** run the instructions of one program at a time, and interrupt it when its time is over.

## Status

| Part | Code | Simulation | Board |
| --- | --- | --- | --- |
| [Processor core](processor-core) | Inherited, three files changed | Partly passed | Not run |
| [Timer](timer) | Inherited, not connected | Not run | Not run |
| Bus connection | Not built | Not run | Not run |
| Program memory | Not built | Not run | Not run |
| Main memory | Type not decided. The inherited [SDRAM controller](../../../src/non_isa/sdram_controller) was made for another board | Not run | Not run |
| UART | Not built. The repository has only a small [C driver](../../../benchmarks/uart/uart.c) that sends text | Not run | Not run |
| HDMI, keyboard | Not decided | | |

## Code

| | |
| --- | --- |
| Inherited top level | [`RV32G_top.sv`](../../../src/RV32G_top.sv) |
| Core with its buses | [`core_wrapper.sv`](../../../src/core_wrapper.sv) |
| New hardware | [`rtl/`](../../../rtl), empty for now |
| Vivado scripts | [`fpga/`](../../../fpga) |

**We need a new top level.** The inherited one uses `rv32g_sys`, `pll_ip` and `reset_release`. They belong to the original Quartus project and are not in this repository, so that file cannot be built for our board.

## Addresses

These are the ranges that the inherited core accepts when it is built for an FPGA. They come from [`pma_check.sv`](../../../src/control/pma_check.sv) and may change for our board.

| Part | From | To |
| --- | --- | --- |
| Program memory | `0x0000_0000` | `0x0003_FFFF` |
| Main memory | `0xC000_0000` | `0xC3FF_FFFF` |
| UART | `0xF000_0000` | `0xF000_0007` |
| Timer | `0xF800_0000` | `0xF800_FFFF` |

In simulation, the same file uses different addresses for the main memory and the UART.

## Go deeper

[Processor core](processor-core), [Interrupt path](processor-core/interrupt-path), [ALU](processor-core/alu), [Timer](timer), [Common parts](../common-parts)
