# Independent core fixes

**Result: PASS in Verilator and Icarus. Not yet run in Vivado.**

| Test | Before | After | Log |
| --- | --- | --- | --- |
| `tb_core_fixes`, 35 named checks | 29 wrong | 0 wrong | [before](core_fixes_before.log), [after](core_fixes_after.log), [Icarus](core_fixes_icarus.log) |
| Official `riscv-tests`, 98 programs | 75 pass | 96 pass | [before](riscv_tests_before.txt), [after](riscv_tests_after.txt) |
| `tb_trap_handler`, 37 checks | | 0 wrong | [after](block_after.log) |
| `tb_core_timer`, every clock, 1,026 runs | | 0 wrong | [after](core_timer_after.log) |

"Before" is this branch with only the cache fix. The old core freezes at check 18, so every later check also counts as wrong there.
Tools: Verilator 5.054 and Icarus Verilog 12.0. Fixes and tests are AI-assisted. A team member must review and repeat them.

## Fixes

| | Problem | Fix |
| --- | --- | --- |
| A | Each floating-point instruction erased the flags of the one before | Flags add up until software clears them |
| B | Atomic instructions lost their result, and `sc.w` was sent as a normal store | Results are written back, and the lock signal is connected |
| C | `wfi` and some `fence` forms trapped as illegal | Accepted. `wfi` does nothing, which the standard allows |
| D | A bad data address was never reported while the program ran from ROM | Only the data address is checked |
| E | A trap could report an old address when execute was still waiting for a load | The trap waits until all results have arrived |
| F | A floating-point instruction **froze the core** while floating point was off | It traps as illegal |
| G | Unknown CSRs and writes to read-only CSRs were accepted. `misa` listed only I and M | They trap as illegal. `misa` lists A, D, F, I and M |
| H | `mret` did not set MPIE, and mstatus accepted modes that do not exist | Both follow the standard |
| I | After `mret` to user mode, a trap did not return to machine mode | It returns, and `ecall` from user mode gives cause 8 |

## The two official tests that still fail

- `ma_data` needs misaligned loads and stores to work. This core traps on them, which the standard allows.
- `pmpaddr` needs memory protection (PMP), which this core does not have.

`move` from `rv32ud` could not be built for a 32-bit core, so it is not counted. The test files are not stored here. They came from github.com/riscv-software-src/riscv-tests, commit `d11abcf`, with a small start file for this memory map.

## Limits

- Not tested: Vivado, synthesis, the board, and RISCOF.
- User mode has no memory protection, and `misa` does not list it.
- Atomics were tested with a memory model that copies the operations of the inherited SDRAM controller, not with that controller.
- `wfi` does not save power.
