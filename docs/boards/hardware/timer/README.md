# Timer

[System map](../..) / [Hardware](..) / **Timer**

![Timer board](board.drawio.svg)

**Purpose:** count clock cycles, and raise an interrupt when the count reaches the alarm value. This ends the quantum of the running process.

## Status

| | |
| --- | --- |
| Code | Inherited, unchanged. This CLINT came from PULP Platform through the baseline: see [NOTICE](../../../../NOTICE.md) |
| Connected to the core | **No.** No file in this repository places `clint_top` in a system |
| Simulation | Not run |
| Board | Not run |

## Registers

Offsets are from the timer's base address, `0xF800_0000` in the inherited address map.

| Register | Offset | Use |
| --- | --- | --- |
| `msip` | `0x0000` | Software interrupt |
| `mtimecmp` low, high | `0x4000`, `0x4004` | The alarm value |
| `mtime` low, high | `0xBFF8`, `0xBFFC` | The count. It goes up by 1 every clock |

**Watch out:**

- `mtimecmp` is 0 after reset, so the timer output is high at once. The boot code must write `mtimecmp` before it turns interrupts on.
- The output stays high until the handler writes a later alarm value. If the handler forgets, the interrupt repeats right after `mret`.

Both points come from reading the code. They have not been simulated.

## Code

| Part | File |
| --- | --- |
| Top, with the bus adapter | [`clint_top.sv`](../../../../src/non_isa/clint/clint_top.sv) |
| Compare and count | [`clint.sv`](../../../../src/non_isa/clint/clint.sv) |
| Registers | [`clint_reg_top.sv`](../../../../src/non_isa/clint/clint_reg_top.sv) |
| Offsets | [`clint_reg_pkg.sv`](../../../../src/non_isa/clint/clint_reg_pkg.sv) |

## Tests

None yet. Needed: one test for this block, then one with the block connected to the core.
