# Logic and shift block in Vivado

**Result: PASS.** 12,057 checks, 0 errors.

| | |
| --- | --- |
| Tested files | `logic_op.sv` and `b_shift.sv` in `src/alu_operators/`, from a downloaded copy of the baseline |
| Testbench | `tb/tb_logic_op.sv` |
| Tool | Vivado 2025.2, behavioral simulation (XSim) |
| Run by | Rei Benedict L. Millano, 28 December 2026 |
| Test written by | AI-assisted. A teammate still needs to review it |

## What was checked

| Part | Checks |
| --- | --- |
| Cases with answers worked out by hand | 9 |
| Every operation, every shift amount from 0 to 31, eight input patterns | 2,048 |
| Random inputs | 10,000 |

The operations are XOR, OR, AND, shift left, shift right logical, shift right arithmetic and the two unused codes. Log: [`xsim.log`](xsim.log)

The first nine cases, 10 ns each:

![First nine cases](first_nine_cases.png)

The full run:

![Full run](full_run.png)

## Limits

- This covers one block of the ALU, not the whole ALU or the core.
- Behavioral simulation does not show timing or operation on the board.
- Personal folder paths in the log were replaced with `<vivado-project>`, `<baseline>` and `<vivado>`. Unrelated console output was removed.
