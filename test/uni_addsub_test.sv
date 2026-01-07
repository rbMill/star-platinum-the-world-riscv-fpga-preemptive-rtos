`ifdef VERILATOR
    `include "test/func_coverage/uni_addsub_cov.sv"
    `include "src/alu_operators/uni_addsub.sv"
    `include "include/param.sv"
    `include "test/func_coverage/randomizer.sv"
`endif

`timescale 1ns/100ps

import uni_addsub_pkg::*;
import param::*;
import randomizer_pkg::*;
module uni_addsub_test;
    
    bit [63:0] out;
    bit overflow;
    bit underflow;
    bit inexact;

    uni_addsub_cov cov = new();

    uni_addsub dut (.op_a(cov.op_a),
                    .op_b(cov.op_b),
                    .ctrl(cov.ctrl),
                    .rm(cov.rm),
                    .out(out),
                    .overflow(overflow),
                    .underflow(underflow),
                    .inexact(inexact));

    bit                     clk;
    bit                     rst_n = 0;
    real                    real_ops_i[2:0];
    bit [2:0][63:0]         bin_ops_i;
    fpnew_pkg::roundmode_e  rnd_mode_i;
    fpnew_pkg::operation_e  op_i;
    bit                     op_mod_i;
    fpnew_pkg::fp_format_e  src_fmt_i = fpnew_pkg::fp_format_e'(1);
    fpnew_pkg::fp_format_e  dst_fmt_i = fpnew_pkg::fp_format_e'(1);
    bit      [63:0]         result_o;
    bit                     in_valid_i;
    bit                     out_valid_o;

    real                    sv_result;

    string ctrl_str[2]  = '{"ADD", "SUB"}; 
    string rm_str[5]    = '{"RNE", "RTZ", "RDN", "RUP", "RMM"}; 

    fpnew_top #(
        .Features       ( fpnew_pkg::RV64D          ),
        .Implementation ( fpnew_pkg::DEFAULT_NOREGS ),
        .TagType        ( logic                     )
    ) ref_mod (
        .clk_i(clk),
        .rst_ni(rst_n),
        .operands_i(bin_ops_i),
        .rnd_mode_i(rnd_mode_i),
        .op_i(op_i),
        .op_mod_i(op_mod_i),
        .src_fmt_i(src_fmt_i),
        .dst_fmt_i(dst_fmt_i),
        .int_fmt_i(),
        .vectorial_op_i(),
        .simd_mask_i(),
        .tag_i(),
        .in_valid_i(in_valid_i),
        .in_ready_o(),
        .flush_i(),
        .result_o(result_o),
        .status_o(),
        .tag_o(),
        .out_valid_o(out_valid_o),
        .out_ready_i(),
        .busy_o(),
        .early_valid_o()
    );


    initial begin
        clk = 0;
        forever begin
            #1 clk = ~clk;
        end
    end

    initial begin

        int file = $fopen("test/tb_cpp/uni_addsub.txt");
        #1; rst_n = 1;

        repeat (TESTNUM) begin
            in_valid_i = 0;
            void'(cov.randomize()); 
            #1;
            cov.rm = 0;
            real_ops_i[2:0] = '{cov.doubleB, cov.doubleA, 1.0};
            bin_ops_i = '{$realtobits(real_ops_i[2]), $realtobits(real_ops_i[1]), $realtobits(real_ops_i[0])};
            rnd_mode_i = fpnew_pkg::roundmode_e'(cov.rm);
            op_i = fpnew_pkg::operation_e'(2);
            op_mod_i = cov.ctrl == 7;
            in_valid_i = 1;

            sv_result = cov.ctrl == 7 ? (cov.doubleA - cov.doubleB) : (cov.doubleA + cov.doubleB);
            #10;

            assert(sv_result == $bitstoreal(dut.out))
            else begin
                $display("TEST FAILED");
                $display("Check tb_cpp/uni_addsub.txt for the error\n");
                $fdisplay(file, "TEST FAILED");
                $fdisplay(file, "\nCTRL: %3s RM: %3s OpA: %g OpB: %g", 
                ctrl_str[cov.ctrl == 7], rm_str[cov.rm], cov.doubleA, cov.doubleB);
                $fdisplay(file, "                OpA: %g   %s", cov.doubleA, ToReadableBinary($realtobits(cov.doubleA)));
                $fdisplay(file, "            DUT_OpA: %g   %s", $bitstoreal(dut.op_a), ToReadableBinary(dut.op_a));
                $fdisplay(file, "                OpB: %g   %s", cov.doubleB, ToReadableBinary($realtobits(cov.doubleB)));
                $fdisplay(file, "            DUT_OpB: %g   %s", $bitstoreal(dut.op_b), ToReadableBinary(dut.op_b));
                $fdisplay(file, "         Normalized: %15s %b", " ", dut.normalized_mant);
                $fdisplay(file, "                Out: %g   %s", $bitstoreal(dut.out), ToReadableBinary(dut.out));
                $fdisplay(file, "Out_Valid: %b  X_Out: %g   %s", out_valid_o, $bitstoreal(result_o), ToReadableBinary(result_o));
                if (cov.rm == 0) begin
                    $fdisplay(file, "Out_Valid: %b SV_Out: %g   %s", out_valid_o, sv_result, ToReadableBinary($realtobits(sv_result)));
                    $fdisplay(file, "Ref_Model == DUT : %s", (sv_result == $bitstoreal(dut.out)) ? "YES" : "NO");
                    $fdisplay(file, "Ref_Model == SV  : %s", (sv_result == $bitstoreal(result_o)) ? "YES" : "NO");
                end
                $fclose(file);
                $error("\n\nSV RESULT != DUT\n");
            end

            // #1; cov.GetExpected();
            // #1;
            // assert (cov.isEqual(out)) begin
            //     `ifdef PASS
            //         $display("PASSED");
            //         if (cov.ctrl inside {0, 1}) begin
            //             $display("CTRL: %d", cov.ctrl);
            //             $display(" OpA: %d", cov.intA);
            //             $display(" OpB: %d", cov.intB);
            //             $display(" Out: %d", out[31:0]);
            //             $display("XOut: %d", cov.int_o);
            //         end
            //         else if (cov.ctrl inside {4, 5}) begin
            //             $display("CTRL: %d", cov.ctrl);
            //             $display(" OpA: %g", cov.singleA);
            //             $display(" OpB: %g", cov.singleB);
            //             $display(" Out: %g", $bitstoreal(out));
            //             $display("XOut: %g", cov.single_o);
            //         end
            //         else if (cov.ctrl inside {6, 7}) begin
            //             $display("CTRL: %d", cov.ctrl);
            //             $display(" OpA: %g", cov.doubleA);
            //             $display(" OpB: %g", cov.doubleB);
            //             $display(" Out: %g", $bitstoreal(out));
            //             $display("XOut: %g", cov.double_o);
            //         end
            //     `endif
            // end 
            // else begin
            //     $display("TEST FAILED");
            //     if (cov.ctrl inside {0, 1}) begin
            //         $display("CTRL: %d", cov.ctrl);
            //         $display(" OpA: %d", cov.intA);
            //         $display(" OpB: %d", cov.intB);
            //         $display(" Out: %d", out[31:0]);
            //         $display("XOut: %d", cov.int_o);
            //     end
            //     else if (cov.ctrl inside {4, 5}) begin
            //         bit [63:0] singleA_bin = $realtobits(cov.singleA);
            //         bit [63:0] singleB_bin = $realtobits(cov.singleB);
            //         bit [63:0] singleO_bin = $realtobits(cov.single_o);

            //         $display("SCIENTIFIC NOTATION");
            //         $display("   CTRL: %d", cov.ctrl);
            //         $display("     RM: %d", cov.rm);
            //         $display("    OpA: %g", cov.singleA);
            //         $display("    OpB: %g", cov.singleB);
            //         $display("    Out: %.30g", $bitstoreal(out));
            //         $display("   XOut: %.30g", cov.single_o);
            //         $display("OutDiff: %g", ($bitstoreal(out) - cov.single_o));
            //         $display("    Tol: %g", EPSILON);
            //         $display("\nBINARY NOTATION");
            //         $display("   CTRL: %d", cov.ctrl);
            //         $display("     RM: %d", cov.rm);
            //         $display("    OpA: %b_%b_  %b", singleA_bin[63], singleA_bin[62:52], singleA_bin[51:0]);
            //         $display("    OpB: %b_%b_  %b", singleB_bin[63], singleB_bin[62:52], singleB_bin[51:0]);
            //         $display("Aligned: %b_%b_ %b", singleA_bin[63], dut.aligned_exp, dut.aligned_a);
            //         $display("Aligned: %b_%b_ %b", singleB_bin[63], dut.aligned_exp, dut.aligned_b);
            //         $display("MantSum: %b_%b_%b", singleB_bin[63], dut.aligned_exp, dut.addsub_o);
            //         $display("    Out: %b_%b_  %b", out[63], out[62:52], out[51:0]);
            //         $display("   XOut: %b_%b_  %b", singleO_bin[63], singleO_bin[62:52], singleO_bin[51:0]);
            //     end
            //     else if (cov.ctrl inside {6, 7}) begin
            //         bit [63:0] doubleA_bin = $realtobits(cov.doubleA);
            //         bit [63:0] doubleB_bin = $realtobits(cov.doubleB);
            //         bit [63:0] doubleO_bin = $realtobits(cov.double_o);

            //         $display("SCIENTIFIC NOTATION");
            //         $display("   CTRL: %d", cov.ctrl);
            //         $display("     RM: %d", cov.rm);
            //         $display("    OpA: %g", cov.doubleA);
            //         $display("    OpB: %g", cov.doubleB);
            //         $display("    Out: %.30g", $bitstoreal(out));
            //         $display("   XOut: %.30g", cov.double_o);
            //         $display("OutDiff: %g", ($bitstoreal(out) - cov.double_o));
            //         $display("    Tol: %g", EPSILON);
            //         $display("\nBINARY NOTATION");
            //         $display("   CTRL: %d", cov.ctrl);
            //         $display("     RM: %d", cov.rm);
            //         $display("    OpA: %b_%b_  %b", doubleA_bin[63], doubleA_bin[62:52], doubleA_bin[51:0]);
            //         $display("    OpB: %b_%b_  %b", doubleB_bin[63], doubleB_bin[62:52], doubleB_bin[51:0]);
            //         $display("Aligned: %b_%b_ %b", doubleA_bin[63], dut.aligned_exp, dut.aligned_a);
            //         $display("Aligned: %b_%b_ %b", doubleB_bin[63], dut.aligned_exp, dut.aligned_b);
            //         $display("MantSum: %b_%b_%b", doubleB_bin[63], dut.aligned_exp, dut.addsub_o);
            //         $display("    Out: %b_%b_  %b", out[63], out[62:52], out[51:0]);
            //         $display("   XOut: %b_%b_  %b", doubleO_bin[63], doubleO_bin[62:52], doubleO_bin[51:0]);
            //     end
            //     $finish();
            // end
        end

        $fclose(file);
        $display("TEST PASSED");
        $finish();
    end

    function string ToReadableBinary(bit [63:0] in, bit isDouble = 1);
        if (isDouble)
            return $sformatf("%b_%b_%b", in[63], in[62 -: 11], in[51:0]);
        else
            return $sformatf("%b_%b_%b_%b_%b", in[63], in[62:60], in[59 -: 8], in[51 -: 23], in[28:0]);        
    endfunction

endmodule