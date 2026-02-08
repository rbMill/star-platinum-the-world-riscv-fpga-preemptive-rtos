`ifdef VERILATOR
    `include "include/param.sv"
    `include "src/alu_operators/fp_magcomp.sv"
    `include "test/func_coverage/fp_magcomp_cov.sv"
`endif 

import param::*;
import fp_magcomp_pkg::*;
module fp_magcomp_test;

    logic                  gt, lt, eq;
    logic                  x_gt, x_lt, x_eq;

    fp_magcomp fp_mc (  .opa_i(comp.op_a),
                        .opb_i(comp.op_b),
                        .isDouble_i(comp.isDouble),
                        .gt_o(gt),
                        .lt_o(lt),
                        .eq_o(eq));

    fp_magcomp_cov comp = new();

    `ifdef TIMEOUT
        initial begin
            #100ms;
            $display("TIMEOUT");
            comp.print_cover();
            $finish();
        end
    `endif

    initial begin
        do begin
            repeat (TESTNUM) begin
                void'(comp.randomize());
                
                #1; comp.GetExpected(x_gt, x_lt, x_eq);
                #1; comp.sample();
                #1;

                assert ((gt == x_gt) && (lt == x_lt) && (eq == x_eq)) begin
                    `ifdef PASS
                        if (comp.isDouble) begin
                            $display("PASSED -> IsDouble: %b OpA: %g OpB: %g Out(gle): %b Exp: %b", comp.isDouble, comp.doubleA, comp.doubleB, {gt, lt, eq}, {x_gt, x_lt, x_eq});
                        end
                        else begin
                            $display("PASSED -> IsDouble: %b OpA: %g OpB: %g Out(gle): %b Exp: %b", comp.isDouble, comp.singleA, comp.singleB, {gt, lt, eq}, {x_gt, x_lt, x_eq});
                        end
                    `endif
                end
                else   begin 
                    $display("Test Failed\n");
                    if (comp.isDouble) begin
                        $display("FAILED -> IsDouble: %b OpA: %g OpB: %g Out(gle): %b Exp(gle): %b", comp.isDouble, comp.doubleA, comp.doubleB, {gt, lt, eq}, {x_gt, x_lt, x_eq});
                        $display("OpA: %b_%b_%b", comp.b_doubleA[63], comp.b_doubleA[62:52], comp.b_doubleA[51:0]);
                        $display("OpB: %b_%b_%b", comp.b_doubleB[63], comp.b_doubleB[62:52], comp.b_doubleB[51:0]);
                    end
                    else begin
                        $display("FAILED -> IsDouble: %b OpA: %g OpB: %g Out(gle): %b Exp(gle): %b", comp.isDouble, comp.singleA, comp.singleB, {gt, lt, eq}, {x_gt, x_lt, x_eq});
                        $display("OpA: %b_%b_%b_%b", comp.b_singleA[63], comp.b_singleA[62:52], comp.b_singleA[51:29], comp.b_singleA[28:0]);
                        $display("OpB: %b_%b_%b_%b", comp.b_singleB[63], comp.b_singleB[62:52], comp.b_singleB[51:29], comp.b_singleB[28:0]);
                    end
                    $error("TEST FAILED");
                end        
            end

            `ifdef PARTIAL_COV
                $display("PARTIAL COVERAGE RESULT DONE");
                comp.print_cover();
            `endif

        end
        while (comp.isCovered());

        comp.print_cover();
        $display("TEST PASSED");
        $finish;

    end

endmodule

