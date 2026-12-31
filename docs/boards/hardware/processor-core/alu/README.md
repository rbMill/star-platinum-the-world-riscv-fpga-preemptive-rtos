# ALU

[System map](../../..) / [Hardware](../..) / [Processor core](..) / **ALU**

![ALU board](board.drawio.svg)

**Purpose:** do the arithmetic and logic of each instruction. Integer and floating-point operations share the same four units.

## Status

The code is inherited and unchanged. Nothing here has been tested on the board.

| Group | Unit | Simulation by our team | Inherited test |
| --- | --- | --- | --- |
| 0 | Add, subtract, multiply: [`uni_fma.sv`](../../../../../src/alu_operators/uni_fma.sv) | Not run | [`uni_fma_test.sv`](../../../../../test/uni_fma_test.sv) |
| 1 | Divide, square root: [`uni_divsqrt.sv`](../../../../../src/alu_operators/divsqrt/uni_divsqrt.sv) | Not run | [`uni_divsqrt_tb/`](../../../../../test/uni_divsqrt_tb) |
| 2 | Logic and shift: [`logic_op.sv`](../../../../../src/alu_operators/logic_op.sv) | **Passed**, 12,057 checks in Vivado: [evidence](../../../../../results/2026-12-28_logic_op_vivado) | [`logic_op_test.sv`](../../../../../test/logic_op_test.sv) |
| 3 | Convert, compare, sign, classify: [`op_grp3.sv`](../../../../../src/alu_operators/op_grp3.sv) | Not run | [`conv_test.sv`](../../../../../test/conv_test.sv), [`fp_comp_test.sv`](../../../../../test/fp_comp_test.sv), [`sign_inj_test.sv`](../../../../../test/sign_inj_test.sv), [`classify_test.sv`](../../../../../test/classify_test.sv) |

The inherited tests are links only. No results from them are saved in this repository.

## Code

| | |
| --- | --- |
| Whole ALU, including the output select | [`alu_top.sv`](../../../../../src/datapath/execute/alu_top.sv) |
| Our testbench for group 2 | [`tb_logic_op.sv`](../../../../../tb/tb_logic_op.sv) |
