`ifdef VERILATOR
    `include "test/func_coverage/logic_op_cov.sv"
    `include "include/param.sv"
    `include "src/alu_operators/logic_op.sv"
`endif

`timescale 1ns/100ps
import logic_op_pkg::*;
import param::*;
module logic_op_test;
    bit [31:0] out, x_out;

    logic_op_cov comp = new();

    logic_op dut (.opa_i(comp.op_a),
                  .opb_i(comp.op_b),
                  .ctrl_i(comp.ctrl),
                  .out(out) );
    
    initial begin
        #100ms;
        $display("TIMEOOUT");
        comp.print_cover();
        $finish;
    end

    initial begin
        do begin
            for (int i = 0; i < TESTNUM ; i++ ) begin
                void'(comp.randomize());

                if (i inside {[0:1000]}) begin
                    comp.op_a = 2**32-1;
                end
                else if (i inside {[1001:2000]}) begin
                    comp.op_a = 2**32-1;
                    comp.op_b = 2**32-1;
                end
                else if (i inside {[2001:3000]}) begin
                    comp.op_a = 2**32-1;
                    comp.op_b = 0;
                end
                else if (i inside {[3001:4000]}) begin
                    comp.op_a = 0;
                    comp.op_b = 0;
                end
                else if (i inside {[4001:5000]}) begin
                    comp.op_a = 0;
                end
                else if (i inside {[5001:6000]}) begin
                    comp.op_a = -2**31;
                    comp.op_b = -2**31;
                end
                else if (i inside {[6001:7000]}) begin
                    comp.op_a = 2**31-1;
                    comp.op_b = 2**31-1;
                end
                else if (i inside {[7001:8000]}) begin
                    comp.op_a = -2**31;
                    comp.op_b = 0;
                end
                else if (i inside {[8001:9000]}) begin
                    comp.op_a = 2**31-1;
                    comp.op_b = -2**31;
                end
                else if (i inside {[9001:10000]}) begin
                    comp.op_a = 2**31-1;
                    comp.op_b = 0;
                end
                else if (i inside {[10001:11000]}) begin
                    comp.op_a = 32'hCCCCCCCD;
                    comp.op_b = 32'hCCCCCCCD;
                end
                
                #1; comp.GetExpected(x_out);

                #1; comp.sample();

                assert (out == x_out) begin
                    `ifdef PASS
                        $display("PASSED -> CTRL: %d OpA: %b OpB: %b Out: %b", comp.ctrl, comp.op_a, comp.op_b, out);
                    `endif                         
                end 
                else   begin
                   int opa_disp = comp.op_a;
                   int opb_disp = comp.op_b;
                   int out_disp = out;
                   int x_out_disp = x_out;
                    $display("TEST FAILED");
                    $display("CTRL: %d OpA: %b OpB: %b", comp.ctrl, comp.op_a, comp.op_b);
                    $display("CTRL: %d OpA: %d OpB: %d", comp.ctrl, opa_disp, opb_disp);
                    $display("         Out: %d", out_disp);
                    $display("Expected_Out: %d", x_out_disp);
                    $error("TEST FAILED");
                end
            end

            `ifdef PARTIAL_COV
                comp.print_cover();
            `endif

        end
        while (comp.isCovered(MIN_COVER));

        // Makakapunta lang sa part na to si simulation if pass lahat ng input at lahat ng coverpoints sa cov_array ay > MIN_COVER
        comp.print_cover();
        $display("TEST PASSED");
        $display("See coverage_report/logic_op_cov.txt for the coverage results");
        $finish();

    end

endmodule