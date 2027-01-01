# Interrupt tests in Vivado

| Test | Tool | Result | Log |
| --- | --- | --- | --- |
| `trap_handler` block | Vivado 2025.2 | **PASS**, 28 checks | [log](block_vivado.log) |
| Full core, first run | Vivado 2025.2 | **FAIL**, even without interrupts | [log](core_vivado_first_run.log) |
| Full core, before the cache fix | Icarus Verilog 12.0 | FAIL, 625 wrong instructions | [log](core_icarus_before_fix.log) |
| Full core, after the cache fix | Icarus Verilog 12.0 | PASS, 42 runs | [log](core_icarus_after_fix.log) |
| Full core, after the cache fix | Verilator 5.054 | PASS, 1,026 runs | [log](core_verilator_after_fix.log) |
| Full core, after the cache fix | Vivado 2025.2 | **Not yet run** | |

Vivado was run by Rei Millano. The other runs, the diagnosis and the fix are AI-assisted.

## Cause of the failure

In `src/datapath/fetch/inst_cache.sv`, one `always_comb` block read `tag_match` first and set `prefix` last. But `tag_match` depends on `prefix`. When the program entered a new cache line, an event-driven simulator could use the old match for one clock. The core then ran the instruction from address `0x00` instead of `0x80`.

The fix sets `prefix` and `index` outside that block. The logic itself does not change.

Verilator reorders combinational logic, so it did not show the problem. The cause was found in Icarus, which fails in a similar way. Only a new Vivado run can confirm that it was also the cause there.
Icarus cannot read the interfaces directly, so the code was first converted with sv2v 0.0.13.
