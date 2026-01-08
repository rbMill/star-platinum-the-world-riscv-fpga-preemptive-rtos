`ifdef VERILATOR
    `include "test/func_coverage/uni_addsub_cov.sv"
    `include "src/alu_operators/uni_addsub.sv"
    `include "include/param.sv"
    `include "test/base_class/randomizer_pkg.sv"
`endif

`timescale 1ns/100ps

import uni_addsub_pkg::*;
import param::*;
import randomizer_pkg::*;
module uni_addsub_test;
    
    bit [63:0] dut_out;
    bit overflow;
    bit underflow;
    bit inexact;

    uni_addsub_cov cov = new();

    bit                     clk;
    bit                     rst_n = 0;
    real                    real_ops_i[2:0];
    bit [2:0][63:0]         bin_ops_i;
    fpnew_pkg::roundmode_e  rnd_mode_i;
    fpnew_pkg::operation_e  op_i;
    bit                     op_mod_i;
    fpnew_pkg::fp_format_e  src_fmt_i = fpnew_pkg::fp_format_e'(1);
    fpnew_pkg::fp_format_e  dst_fmt_i = fpnew_pkg::fp_format_e'(1);
    bit      [63:0]         ref_result;
    bit                     in_valid_i;
    bit                     out_valid_o;

    real                    sv_result;

    string ctrl_str[2]  = '{"ADD", "SUB"}; 
    string rm_str[5]    = '{"RNE", "RTZ", "RDN", "RUP", "RMM"}; 

    bit      [63:0]         doubleA_bin;
    bit      [63:0]         doubleB_bin;
    int                     denormA_count;
    int                     denormB_count;
    int                     error_count;
    int                     denorm_error_count;
    int                     denorm_error_subtraction_count;

    uni_addsub dut (.op_a(cov.op_a),
                    .op_b(cov.op_b),
                    .ctrl(cov.ctrl),
                    .rm(cov.rm),
                    .out(dut_out),
                    .overflow(overflow),
                    .underflow(underflow),
                    .inexact(inexact));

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
        .in_valid_i(in_valid_i),
        .result_o(ref_result),
        .out_valid_o(out_valid_o)
    );


    initial begin
        clk = 0;
        forever begin
            #1 clk = ~clk;
        end
    end

    initial begin

        int file = $fopen("test/tb_results/uni_addsub.txt");
        #1; rst_n = 1;

        repeat (3) begin
           repeat (2**20) begin
                in_valid_i = 0;
                void'(cov.randomize()); 
                #1;
                cov.rm = 0;
                // cov.doubleA = $bitstoreal('b0000000000100000100100001000001010111010000100011100110000111101);
                // cov.doubleB = $bitstoreal('b1000000000100110110111001110110000101100101001010110010010000010);
                // cov.op_a    = 'b0000000000100000100100001000001010111010000100011100110000111101;
                // cov.op_b    = 'b1000000000100110110111001110110000101100101001010110010010000010;
                
                #1;
                bin_ops_i = '{cov.op_b, cov.op_a, $realtobits(1.0)};
                rnd_mode_i = fpnew_pkg::roundmode_e'(cov.rm);
                op_i = fpnew_pkg::operation_e'(2);
                op_mod_i = cov.ctrl == 7;
                in_valid_i = 1;

                #10;

                cov.sample(dut_out, {dut.overflow, dut.underflow, dut.inexact});

                assert(ref_result == dut_out) begin
                    
                end

                else begin
                    error_count += 1;
                    $display("TEST FAILED");
                    $display("Check tb_cpp/uni_addsub.txt for the error\n");
                    $fdisplay(file, "TEST FAILED");
                    $fdisplay(file, "\nCTRL: %3s RM: %3s OpA: %g OpB: %g", 
                    ctrl_str[cov.ctrl == 7], rm_str[cov.rm], $bitstoreal(cov.op_a), $bitstoreal(cov.op_b));
                    $fdisplay(file, "                OpA: %g   %s", $bitstoreal(cov.op_a), ToReadableBinary(cov.op_a));
                    $fdisplay(file, "            DUT_OpA: %g   %s", $bitstoreal(dut.op_a), ToReadableBinary(dut.op_a));
                    $fdisplay(file, "                OpB: %g   %s", $bitstoreal(cov.op_b), ToReadableBinary(cov.op_b));
                    $fdisplay(file, "            DUT_OpB: %g   %s", $bitstoreal(dut.op_b), ToReadableBinary(dut.op_b));
                    $fdisplay(file, "            ExpDiff: %15s %d", " ", dut.align.exp_diff);
                    $fdisplay(file, "NotYet ShiftedMantA: %15s %b", " ", dut.align.prep_manta);
                    $fdisplay(file, "       ShiftedMantA: %15s %b", " ", dut.align.manta_o);
                    $fdisplay(file, "NotYet ShiftedMantB: %15s %b", " ", dut.align.prep_mantb);
                    $fdisplay(file, "       ShiftedMantB: %15s %b", " ", dut.align.mantb_o);
                    $fdisplay(file, "            MantSum: %15s %b", " ", dut.addsub_o);
                    $fdisplay(file, "         SV MantSum: %15s %b", " ", (dut.align.manta_o > dut.align.mantb_o) ?
                                                                        (dut.align.manta_o - dut.align.mantb_o) :
                                                                        (dut.align.mantb_o - dut.align.manta_o));
                    $fdisplay(file, "     Norm ZeroCount: %15s %d", " ", dut.norm.zero_count);
                    $fdisplay(file, "     Norm   Old Exp: %15s %d", " ", dut.norm.old_exp);
                    $fdisplay(file, "   Norm Shift Count: %15s %d", " ", dut.norm.shift_count);
                    $fdisplay(file, "    Aligner   Exp_o: %15s %b", " ", dut.aligned_exp);
                    $fdisplay(file, "Normalizer Bshift_o: %15s %b", " ", dut.norm.bshift_out);
                    $fdisplay(file, "         Normalized: %15s %b", " ", dut.normalized_mant);
                    $fdisplay(file, "                Out: %g   %b", $bitstoreal(dut_out), dut_out);
                    $fdisplay(file, "Out_Valid: %b  X_Out: %g   %b", out_valid_o, $bitstoreal(ref_result), ref_result);
                    $fdisplay(file, "                Out: %g   %s", $bitstoreal(dut_out), ToReadableBinary(dut_out));
                    $fdisplay(file, "Out_Valid: %b  X_Out: %g   %s", out_valid_o, $bitstoreal(ref_result), ToReadableBinary(ref_result));
                    $fdisplay(file, "         Error Diff: %g", $bitstoreal(ref_result) - $bitstoreal(dut_out));
                    $fdisplay(file, "  Binary Error Diff: %d", ref_result - dut_out);
                    
                    $fdisplay(file, "Ref_Model == DUT : %s", (sv_result == $bitstoreal(dut_out)) ? "YES" : "NO");
                    $display("Error Count: %0d\n", error_count);
                    $display("\nDUT RESULT DOES NOT MATCH THE CVFPU REFERENCE MODEL\n");
                    // $fclose(file);
                end
            end            
            cov.print_cover();

        end
        $fclose(file);
        $display("ERROR: %d", error_count);
        cov.print_cover();
        $finish();
    end

    function string ToReadableBinary(bit [63:0] in, bit isDouble = 1);
        if (isDouble)
            return $sformatf("%b_%b_%b", in[63], in[62 -: 11], in[51:0]);
        else
            return $sformatf("%b_%b_%b_%b_%b", in[63], in[62:60], in[59 -: 8], in[51 -: 23], in[28:0]);        
    endfunction

endmodule