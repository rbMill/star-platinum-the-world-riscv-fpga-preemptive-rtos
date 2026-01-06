`ifdef VERILATOR
    `include "test/func_coverage/uni_addsub_cov.sv"
    `include "src/alu_operators/uni_addsub.sv"
    `include "include/param.sv"
`endif

import uni_addsub_pkg::*;
import param::*;
module uni_addsub_test;
    
    bit [63:0] out;
    bit overflow;
    bit underflow;
    bit inexact;

    uni_addsub dut (.op_a(cov.op_a),
                    .op_b(cov.op_b),
                    .ctrl(cov.ctrl),
                    .rm(cov.rm),
                    .out(out),
                    .overflow(overflow),
                    .underflow(underflow),
                    .inexact(inexact));

    uni_addsub_cov cov = new();

    initial begin

        repeat (TESTNUM) begin
            void'(cov.randomize()); 
            #1; cov.GetExpected();
            #1;
            assert (cov.isEqual(out)) begin
                `ifdef PASS
                    $display("PASSED");
                    if (cov.ctrl inside {0, 1}) begin
                        $display("CTRL: %d", cov.ctrl);
                        $display(" OpA: %d", cov.intA);
                        $display(" OpB: %d", cov.intB);
                        $display(" Out: %d", out[31:0]);
                        $display("XOut: %d", cov.int_o);
                    end
                    else if (cov.ctrl inside {4, 5}) begin
                        $display("CTRL: %d", cov.ctrl);
                        $display(" OpA: %g", cov.singleA);
                        $display(" OpB: %g", cov.singleB);
                        $display(" Out: %g", $bitstoreal(out));
                        $display("XOut: %g", cov.single_o);
                    end
                    else if (cov.ctrl inside {6, 7}) begin
                        $display("CTRL: %d", cov.ctrl);
                        $display(" OpA: %g", cov.doubleA);
                        $display(" OpB: %g", cov.doubleB);
                        $display(" Out: %g", $bitstoreal(out));
                        $display("XOut: %g", cov.double_o);
                    end
                `endif
            end 
            else begin
                $display("TEST FAILED");
                if (cov.ctrl inside {0, 1}) begin
                    $display("CTRL: %d", cov.ctrl);
                    $display(" OpA: %d", cov.intA);
                    $display(" OpB: %d", cov.intB);
                    $display(" Out: %d", out[31:0]);
                    $display("XOut: %d", cov.int_o);
                end
                else if (cov.ctrl inside {4, 5}) begin
                    bit [63:0] singleA_bin = $realtobits(cov.singleA);
                    bit [63:0] singleB_bin = $realtobits(cov.singleB);
                    bit [63:0] singleO_bin = $realtobits(cov.single_o);

                    $display("SCIENTIFIC NOTATION");
                    $display("   CTRL: %d", cov.ctrl);
                    $display("     RM: %d", cov.rm);
                    $display("    OpA: %g", cov.singleA);
                    $display("    OpB: %g", cov.singleB);
                    $display("    Out: %.30g", $bitstoreal(out));
                    $display("   XOut: %.30g", cov.single_o);
                    $display("OutDiff: %g", ($bitstoreal(out) - cov.single_o));
                    $display("    Tol: %g", EPSILON);
                    $display("\nBINARY NOTATION");
                    $display("   CTRL: %d", cov.ctrl);
                    $display("     RM: %d", cov.rm);
                    $display("    OpA: %b_%b_  %b", singleA_bin[63], singleA_bin[62:52], singleA_bin[51:0]);
                    $display("    OpB: %b_%b_  %b", singleB_bin[63], singleB_bin[62:52], singleB_bin[51:0]);
                    $display("Aligned: %b_%b_ %b", singleA_bin[63], dut.aligned_exp, dut.aligned_a);
                    $display("Aligned: %b_%b_ %b", singleB_bin[63], dut.aligned_exp, dut.aligned_b);
                    $display("MantSum: %b_%b_%b", singleB_bin[63], dut.aligned_exp, dut.addsub_o);
                    $display("    Out: %b_%b_  %b", out[63], out[62:52], out[51:0]);
                    $display("   XOut: %b_%b_  %b", singleO_bin[63], singleO_bin[62:52], singleO_bin[51:0]);
                end
                else if (cov.ctrl inside {6, 7}) begin
                    bit [63:0] doubleA_bin = $realtobits(cov.doubleA);
                    bit [63:0] doubleB_bin = $realtobits(cov.doubleB);
                    bit [63:0] doubleO_bin = $realtobits(cov.double_o);

                    $display("SCIENTIFIC NOTATION");
                    $display("   CTRL: %d", cov.ctrl);
                    $display("     RM: %d", cov.rm);
                    $display("    OpA: %g", cov.doubleA);
                    $display("    OpB: %g", cov.doubleB);
                    $display("    Out: %.30g", $bitstoreal(out));
                    $display("   XOut: %.30g", cov.double_o);
                    $display("OutDiff: %g", ($bitstoreal(out) - cov.double_o));
                    $display("    Tol: %g", EPSILON);
                    $display("\nBINARY NOTATION");
                    $display("   CTRL: %d", cov.ctrl);
                    $display("     RM: %d", cov.rm);
                    $display("    OpA: %b_%b_  %b", doubleA_bin[63], doubleA_bin[62:52], doubleA_bin[51:0]);
                    $display("    OpB: %b_%b_  %b", doubleB_bin[63], doubleB_bin[62:52], doubleB_bin[51:0]);
                    $display("Aligned: %b_%b_ %b", doubleA_bin[63], dut.aligned_exp, dut.aligned_a);
                    $display("Aligned: %b_%b_ %b", doubleB_bin[63], dut.aligned_exp, dut.aligned_b);
                    $display("MantSum: %b_%b_%b", doubleB_bin[63], dut.aligned_exp, dut.addsub_o);
                    $display("    Out: %b_%b_  %b", out[63], out[62:52], out[51:0]);
                    $display("   XOut: %b_%b_  %b", doubleO_bin[63], doubleO_bin[62:52], doubleO_bin[51:0]);
                end
                $finish();
            end
        end

        $display("TEST PASSED");
        $finish();
    end

endmodule