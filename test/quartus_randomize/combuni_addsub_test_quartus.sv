`ifdef VERILATOR
    `include "include/param.sv"
    `include "include/typedefs.sv"
    `include "src/fpga_wreg/combuni_addsub_wreg.sv"
    `include "test/quartus_randomize/pipeuni_addsub_rnd_pkg.sv"
`endif

`timescale 1ns/100ps

module combuni_addsub_test_quartus;

import typedefs::*;
import param::*;
import pipeuni_addsub_rnd_pkg::*;

    // DUT Signals
    bit [63:0] op_a;	
    bit [63:0] op_b;	
    bit [ 2:0] ctrl;
    bit [ 2:0] rm;
    bit [63:0] out;
    bit [ 3:0] dut_flags;
    pipeuni_addsub_rnd rnd;

    bit clk;
    initial begin
        clk = 0;
        forever begin
            #30; clk = ~clk;
        end
    end

    // Module Instances
    combuni_addsub_wreg dut (
            .clk(clk),
		    .opa_i(op_a),
            .opb_i(op_b),
            .ctrl_i(ctrl),
            .rm_i(rm_t'(rm)),
            .out(out),
            .nv_o(dut_flags[3]),
            .of_o(dut_flags[2]),
            .uf_o(dut_flags[1]),
            .nx_o(dut_flags[0]));

    initial begin
        $dumpfile("combuni_addsub_test_quartus.vcd");
        $dumpvars(0, dut);
    end

    initial begin
	    rnd = new();
        op_a = 0;
        op_b = 0;
        ctrl = 0;
        rm   = RNE;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        for (int i = 0; i < 4; i++) begin

            repeat (TESTNUM) begin
                void'(rnd.random(i)); 
                op_a = rnd.op_a;
                op_b = rnd.op_b;
                ctrl = rnd.ctrl;
                rm   = rnd.rm;
                @(posedge clk);
           end

        end
        $finish();
    end

endmodule
