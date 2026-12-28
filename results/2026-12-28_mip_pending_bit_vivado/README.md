# Timer-pending bit, before and after the fix, in Vivado

**Result:** the inherited code fails 1 of 3 checks. With line 31 changed, all 3 checks pass. The fix was merged in pull request #2 (commit `ade898a`).

| | |
| --- | --- |
| Tested file | `csr_mip.sv` from a downloaded copy of the baseline, before and after the same one-line change |
| Testbench | `tb/tb_csr_mip.sv` |
| Tool | Vivado 2025.2, behavioral simulation (XSim) |
| Run by | Rei Benedict L. Millano, 28 December 2026 |
| Test written by | AI-assisted. A teammate still needs to review it |

## The change

```diff
-        else if (irq_uart | soft_intr | timer_intr) begin
+        else begin
```

## Comparison

| Check | Before | After |
| --- | --- | --- |
| After reset, MTIP is 0 | ok | ok |
| Timer output high, MTIP is 1 | ok | ok |
| 5 cycles after the timer output goes low, MTIP is 0 | **FAIL**, MTIP is 1 | ok |

MTIP is bit 7 of `mip`, so it appears as 128 in the waveforms. The timer output goes low at 100 ns.

**Before:** `mip` stays at 128 until the end. Log: [`before.log`](before.log)

![Before the fix, mip stays at 128](before.png)

**After:** `mip` returns to 0 at 110 ns, the next rising clock edge. Log: [`after.log`](after.log)

![After the fix, mip returns to 0 at 110 ns](after.png)

## Limits

- Only this block was tested. The full core in Vivado, synthesis and the board were not.
- The UART and software interrupt inputs must now stay high until they are handled. A one-clock pulse is no longer remembered.
- Personal folder paths in the logs were replaced with `<vivado-project>`, `<baseline>` and `<vivado>`. Unrelated console output was removed.
