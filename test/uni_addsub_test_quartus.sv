`ifdef VERILATOR
    `include "include/param.sv"
    `include "include/typedefs.sv"
    `include "src/alu_operators/uni_addsub.sv"
    `include "test/base_class/randomizer_pkg.sv"
`endif

`timescale 1ns/100ps

import typedefs::*;
import param::*;
import randomizer_pkg::*;
module uni_addsub_test_quartus;

    // DUT Signals
    bit [63:0] op_a;	
    bit [63:0] op_b;	
    bit [ 2:0] ctrl;
    bit [ 2:0] rm;
    bit [63:0] out;
    bit [ 2:0] dut_flags;
    rand_class cov;


    // Module Instances
    uni_addsub dut (
		    .op_a(op_a),
                    .op_b(op_b),
                    .ctrl(ctrl),
                    .rm(rm_t'(rm)),
                    .out(out),
                    .of(dut_flags[2]),
                    .uf(dut_flags[1]),
                    .nx(dut_flags[0]));

    initial begin
        $dumpfile("uni_addsub_test_quartus_2.vcd");
        $dumpvars(99, dut);
    end

    initial begin
	    cov = new();
        for (int i = 0; i < 4; i++) begin

            repeat (TESTNUM) begin
                void'(cov.random(i)); 
                op_a = cov.op_a;
                op_b = cov.op_b;
                ctrl = cov.ctrl;
                rm   = cov.rm;
                #18;
           end

        end
        $finish();
    end

endmodule
