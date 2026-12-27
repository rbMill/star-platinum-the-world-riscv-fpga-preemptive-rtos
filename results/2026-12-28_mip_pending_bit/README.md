# Timer-pending bit in the inherited code

**Result: FAIL.** The bit is set when the timer output rises, but it does not clear when the output falls.

| | |
| --- | --- |
| Tested file | `src/control/csr/csr_mip.sv` in the baseline, commit `e7db288` |
| Testbench | `tb/tb_csr_mip.sv` |
| Tool | Verilator 5.054 |
| Test written by | AI-assisted. A team member must review and repeat it |

## Cause

Line 31 updates the pending bits only while an interrupt input is high:

```systemverilog
else if (irq_uart | soft_intr | timer_intr) begin
```

When the timer output goes low and no other input is high, `mip[7]` keeps its old value of 1.

## Expected effect

After the handler sets the next timer value and returns, the core would be interrupted again at once. This effect has not been tested on the full core.

## Possible fix

Let the bits follow their inputs on every cycle, by changing that line to `else begin`. The same testbench passes with this change. Check the effect on software and UART interrupts before using it.
