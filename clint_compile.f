--lint-only
-Wall
--top-module clint

//file lists
include/clint/clint_assertions.svh
include/clint/clint_assign.svh
include/clint/clint_typedef.svh
include/clint/clint_registers.svh

src/non_isa/clint/clint.sv
src/non_isa/clint/clint_reg_pkg.sv
src/non_isa/clint/clint_reg_top.sv
src/non_isa/clint/register_interface/prim_subreg.sv
src/non_isa/clint/register_interface/prim_subreg_arb.sv