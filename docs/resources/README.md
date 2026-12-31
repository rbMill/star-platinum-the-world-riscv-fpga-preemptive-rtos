# Resources

**Links only.** This repository is public, so do not upload manuals, papers or books that belong to someone else.

## Board and FPGA

| Resource | Use it for |
| --- | --- |
| [A7-Lite reference manual](https://fpga-docs.microphase.cn/en/latest/DEV_BOARD/A7-LITE/A7-Lite_Reference_Manual.html) (MicroPhase) | Pins, parts and the schematic link |
| [A7-LITE-xdc](https://github.com/aleiei/A7-LITE-xdc) (community) | Other pin constraints. Check them against the schematic first |
| [DS180, 7 Series overview](https://docs.amd.com/v/u/en-US/ds180_7Series_Overview) (AMD) | How much logic and memory our FPGA has |
| [DS181, Artix-7 data sheet](https://docs.amd.com/v/u/en-US/ds181_Artix_7_Data_Sheet) (AMD) | Electrical and speed limits |
| [UG900, Vivado logic simulation 2025.2](https://docs.amd.com/r/2025.2-English/ug900-vivado-logic-simulation) (AMD) | Running testbenches and reading waveforms |

## Processor

| Resource | Use it for |
| --- | --- |
| [RISC-V privileged architecture, version 20241017](https://docs.riscv.org/reference/isa/extensions/priv-1p13/_attachments/riscv-privileged-priv_1_13.pdf) (RISC-V International) | Interrupts, `mstatus`, `mtvec`, `mepc`, `mret` and the timer registers. Read chapter 3 |
| [purrt7571/rv32modharvard](https://github.com/purrt7571/rv32modharvard) | The processor we continue |
| [openhwgroup/cvfpu](https://github.com/openhwgroup/cvfpu) | The inherited floating-point unit files |

## Add a link

Add one row with the title, who made it, and what our team uses it for. Papers cited in the manuscript stay in its reference list.
