# Timer interrupt fixes

**Result: PASS in Verilator.** Six problems were fixed. After the fixes, a program interrupted at every possible clock gives the same results as without interrupts. The Vivado results are [here](../2026-12-28_timer_interrupt_vivado).

| | |
| --- | --- |
| Changed files | `src/control/trap_handler.sv`, `src/riscv_core.sv` |
| Testbenches | `tb/tb_trap_handler.sv` (one block), `tb/core/tb_core_timer.sv` (full core) |
| Tool | Verilator 5.054. Icarus Verilog 12.0 also passes the block test |
| Fixes and tests written by | AI-assisted. A team member must review and repeat them |

## Fixes, in commit order

Wrong runs are out of 1,026 on the full core, counted after each fix.

| | Problem | Fix | Wrong runs |
| --- | --- | --- | --- |
| | Inherited code | | 969 |
| 1 | Only bit 0 was tested, so cause and saved PC were never set | Use `\|intr_triggered` | 856 |
| 2 | The cancelled instruction was skipped after `mret` | Save `ex_pc`, not `ex_pc_next` | 309 |
| 3 | UART (bit 16) and most other bits gave cause 0 | Simpler encoder, lowest bit first | 309 |
| 4 | An interrupt during an empty execute stage saved PC 0 | New input `ex_valid` | 129 |
| 5 | An interrupt on a return that waits for its address gave cause 0 | Interrupts go before exceptions | 88 |
| 6 | An interrupted `csrrw` wrote its register twice, so the old value was lost | No CSR write while a trap is taken | **0** |

Fix 3 does not change the count because this program uses only the timer. The block test covers it.

## Final runs

| Test | Runs or checks | Wrong | Log |
| --- | --- | --- | --- |
| `trap_handler` block | 28 checks | 0 | [log](block_after.log) |
| Full core, every clock | 1,026 runs, 1,982 interrupts | 0 | [log](core_after_every_clock.log) |
| Full core, fastest memory, every 3rd clock | 325 runs, 595 interrupts | 0 | [log](core_after_latency0.log) |
| Full core, slow memory, random power-up values, every 3rd clock | 403 runs, 1,136 interrupts | 0 | [log](core_after_latency9.log) |

The counts after each fix are in [this log](core_after_each_fix.log). The slow-memory runs used `LIMIT=100000`. With the default limit, 2 runs were still working when time ran out.

The program mixes arithmetic, loads, stores, branches, calls, multiply, divide, double-precision floating point and CSR instructions.

## Repeat it in Vivado

With no project open, use **Tools > Run Tcl Script** and pick `fpga/run_interrupt_tests.tcl`. It tries every 25th clock (42 runs) to save time.

## Limits

- The testbench drives the timer signal. The inherited CLINT is not connected yet.
- UART and software interrupts were tested on the block only, not on the full core.
- Not tested: synthesis, timing, the board, and the RISCOF suite after these changes.
- Atomic instructions are not in the program.
