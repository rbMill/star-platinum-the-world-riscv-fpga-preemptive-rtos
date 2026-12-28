# Trap handler with interrupts, inherited code

**Result: FAIL.** 8 of 24 checks fail. Exceptions work and masked interrupts are ignored. Interrupts are taken, but with the wrong cause and the wrong saved PC.

| | |
| --- | --- |
| Tested file | `src/control/trap_handler.sv`, unchanged, at commit `41fa776` |
| Testbench | `tb/tb_trap_handler.sv` |
| Tool | Verilator 5.020. Icarus Verilog 12.0 fails the same 8 checks |
| Test written by | AI-assisted. A team member must review and repeat it |

## Causes

| Lines | Problem | Effect |
| --- | --- | --- |
| 109, 175 | `global_enable & intr_triggered` widens the 1-bit enable to 32 bits, so only bit 0 can pass | Interrupts at bits 3, 7 and 16 never select their cause or PC |
| 176 | Saves `ex_pc_next`, but the trap cancels the instruction in execute | That instruction would be skipped after `mret` |
| 41 to 84 | The encoder returns 0 for bit 16 | A UART interrupt would report cause 0 instead of 16 |

The second and third problems are hidden until the first is fixed.

## Limits

- Only this block was tested, not the full core, synthesis or the board.
- Interrupts that arrive while execute holds no valid instruction are not covered. That needs a new `ex_valid` input.
- Verilator shows the undefined saved PC as 0. Icarus shows it as `x`.

Log: [`inherited.log`](inherited.log)
