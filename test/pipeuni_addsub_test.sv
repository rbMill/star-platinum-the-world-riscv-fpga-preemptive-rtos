`ifdef VERILATOR
    `include "include/param.sv"
    `include "include/typedefs.sv"
    `include "src/alu_operators/pipeuni_addsub.sv"
    `include "test/func_coverage/pipeuni_addsub_cov_pkg.sv"
    `include "test/scoreboard/uni_addsub_score_pkg.sv"
`endif

`timescale 1ns/100ps

import pipeuni_addsub_cov_pkg::*;
import uni_addsub_score_pkg::*;
import param::*;
import typedefs::dataformat_t;
module pipeuni_addsub_test;

    // Classes
    pipeuni_addsub_cov cov = new();
    uni_addsub_score score = new();

    // DUT Signals
    bit [63:0] dut_out64;
    bit [31:0] dut_out32;
    bit [3:0] dut_flags;
    bit [3:0] ref_flags_concat;

    // Reference Model Signals
    bit                     clk;
    bit                     rst_n = 0;
    bit [2:0][63:0]         bin64_ops_i;
    bit [2:0][31:0]         bin32_ops_i;
    fpnew_pkg::roundmode_e  rnd_mode_i;
    fpnew_pkg::operation_e  op_i;
    bit                     op_mod_i;
    bit      [63:0]         ref_result64;
    bit      [31:0]         ref_result32;
    bit      [63:0]         ref_result;
    bit                     in_valid_i;
    bit                     out_valid_o;
    fpnew_pkg::status_t     ref_flags64;
    fpnew_pkg::status_t     ref_flags32;
    bit       [3:0]         ref_flags;

    // For Display
    string ctrl_str[2]  = '{"ADD", "SUB"}; 
    string rm_str[5]    = '{"RNE", "RTZ", "RDN", "RUP", "RMM"}; 
    dataformat_t datatype;

    // Temporary Variables
    bit      [31:0]         singleA_bin;
    bit      [31:0]         singleB_bin;
    bit                     isCorrect;

    // Module Instances
    pipeuni_addsub dut (
                    .clk(clk),
                    .opa_i(cov.op_a),
                    .opb_i(cov.op_b),
                    .ctrl_i(cov.ctrl),
                    .rm_i(cov.rm),
                    .out(dut_out64),
                    .of_o(dut_flags[2]),
                    .uf_o(dut_flags[1]),
                    .nx_o(dut_flags[0]),
                    .nv_o(dut_flags[3]));

    fpnew_top #(
        .Features       ( fpnew_pkg::RV64D          ),
        .Implementation ( fpnew_pkg::DEFAULT_NOREGS ),
        .TagType        ( logic                     )
    ) ref_mod64 (
        .clk_i(clk),
        .rst_ni(rst_n),
        .operands_i(bin64_ops_i),
        .rnd_mode_i(rnd_mode_i),
        .op_i(op_i),
        .op_mod_i(op_mod_i),
        .src_fmt_i(fpnew_pkg::fp_format_e'(1)),
        .dst_fmt_i(fpnew_pkg::fp_format_e'(1)),
        .in_valid_i(in_valid_i),
        .result_o(ref_result64),
        .status_o(ref_flags64),
        .out_valid_o(out_valid_o)
    );

    fpnew_top #(
        .Features       ( fpnew_pkg::RV32F          ),
        .Implementation ( fpnew_pkg::DEFAULT_NOREGS ),
        .TagType        ( logic                     )
    ) ref_mod32 (
        .clk_i(clk),
        .rst_ni(rst_n),
        .operands_i(bin32_ops_i),
        .rnd_mode_i(rnd_mode_i),
        .op_i(op_i),
        .op_mod_i(op_mod_i),
        .src_fmt_i(fpnew_pkg::fp_format_e'(0)),
        .dst_fmt_i(fpnew_pkg::fp_format_e'(0)),
        .in_valid_i(in_valid_i),
        .result_o(ref_result32),
        .status_o(ref_flags32),
        .out_valid_o(out_valid_o)
    );

    // Clock Generation
    initial begin
        clk = 0;
        forever begin
            #1 clk = ~clk;
        end
    end

    // TIMEOUT
    `ifdef TIMEOUT
        initial begin
            #100ms;
            $error("TIMEOUT at 100ms");
        end
    `endif

    `ifdef VCD
        initial begin
            $dumpfile("pipeuni_addsub.vcd");
            $dumpvars(0, dut);
        end
    `endif

    // int sinfa_count;
    // int sinfb_count;
    // int dinfa_count;
    // int dinfb_count;

    initial begin

        int file = $fopen("test/tb_results/pipeuni_addsub.txt");
        $timeformat(-9, 2, " ns", 15);
        #1; rst_n = 1;

        for (int i = 0; i < 4; i++) begin   : FOR_LOOP

            case (i)
                0 : begin
                    cov.int_only.constraint_mode(1);
                    cov.s_only.constraint_mode(0);
                    cov.d_only.constraint_mode(0);
                    cov.all.constraint_mode(0);
                end
                1 : begin
                    cov.int_only.constraint_mode(0);
                    cov.s_only.constraint_mode(1);
                    cov.d_only.constraint_mode(0);
                    cov.all.constraint_mode(0);
                end
                2 : begin
                    cov.int_only.constraint_mode(0);
                    cov.s_only.constraint_mode(0);
                    cov.d_only.constraint_mode(1);
                    cov.all.constraint_mode(0);
                end
                3 : begin
                    cov.int_only.constraint_mode(0);
                    cov.s_only.constraint_mode(0);
                    cov.d_only.constraint_mode(0);
                    cov.all.constraint_mode(1);       
                end
            endcase
            
           repeat (TESTNUM) begin           : REPEAT_LOOP
                in_valid_i = 0;

                void'(cov.randomize()); 
                
                // if ((cov.ctrl[2:1] == 2'b11) && (&cov.op_a[62:52] && cov.op_a[51:0] == 0)) begin
                //     dinfa_count++;
                // end
                // if ((cov.ctrl[2:1] == 2'b11) && (&cov.op_b[62:52] && cov.op_b[51:0] == 0)) begin
                //     dinfb_count++;
                // end
                // if ((cov.ctrl[2:1] == 2'b10) && (&cov.op_a[59:52] && cov.op_a[51 -: 23] == 0)) begin
                //     sinfa_count++;
                // end
                // if ((cov.ctrl[2:1] == 2'b10) && (&cov.op_b[59:52] && cov.op_b[51 -: 23] == 0)) begin
                //     sinfb_count++;
                // end

                #1;
                // Double Operands
                bin64_ops_i = '{cov.op_b, cov.op_a, $realtobits(1.0)};

                // Single Operands
                singleA_bin = {cov.op_a[63], cov.op_a[52 +: 8], cov.op_a[51 -: 23]};
                singleB_bin = {cov.op_b[63], cov.op_b[52 +: 8], cov.op_b[51 -: 23]};
                bin32_ops_i = '{singleB_bin, singleA_bin, 32'h3F800000};

                // Some Reference Model Input Signal
                rnd_mode_i = fpnew_pkg::roundmode_e'(cov.rm);
                op_i = fpnew_pkg::operation_e'(2);
                op_mod_i = cov.ctrl inside {5, 7};
                in_valid_i = 1;

                // Delay to allow the reference model to process the inputs
                repeat (6) @(posedge clk);

                `ifdef PRINT_UF
                    // Prints whenever underflow is encountered
                    if (dut_flags[1]) begin
                        $display("UNDERFLOW -> DUT: %b REF: %b", dut_flags, ref_flags);
                    end
                `endif

                // PRE-ASSERTION DATA FORMATTING
                case (cov.ctrl)
                    0   : begin
                        ref_result     = cov.intA + cov.intB;
                        datatype        = INT_WITH_UNDERSCORE;
                    end
                    1   : begin
                        ref_result     = cov.intA - cov.intB;
                        datatype        = INT_WITH_UNDERSCORE;
                    end
                    4, 5: begin
                        ref_result     = {ref_result32[31], 3'd0, ref_result32[30 -: 8], ref_result32[22:0], 29'd0};
                        ref_flags  = {ref_flags32.NV, ref_flags32.OF, ref_flags32.UF, ref_flags32.NX};
                        dut_out32       = {dut_out64[63], dut_out64[59 -: 8], dut_out64[51 -: 23]};
                        datatype        = SINGLE_WITH_UNDERSCORE;
                    end
                    6, 7: begin
                        ref_result     = ref_result64;
                        ref_flags  = {ref_flags64.NV, ref_flags64.OF, ref_flags64.UF, ref_flags64.NX};
                        datatype        = DOUBLE_WITH_UNDERSCORE;
                    end
                endcase

                // Checks if the DUT output == Reference Model Output
                case (cov.ctrl)
                    0, 1: isCorrect = ref_result[31:0] == dut_out64[31:0];
                    4, 5: isCorrect = (dut_out32 == ref_result32) && (dut_flags == ref_flags);
                    6, 7: isCorrect = (dut_out64 == ref_result64) && (dut_flags == ref_flags);
                endcase

                // Tallies the error output
                score.check(cov.ctrl, isCorrect);

                // Samples the inputs for functional coverage
                cov.sample(dut_out64, dut_flags);


                //////////////////////////////////////////////////////////////////////
                //                           ASSERTION                              //
                //////////////////////////////////////////////////////////////////////
                assert( isCorrect ) begin
                end

                else begin
                    score.print_error(datatype, cov.ctrl, cov.rm, cov.op_a, cov.op_b, dut_out64, ref_result, dut_flags, ref_flags);

                    `ifdef DETAILED_ERROR
                        $fdisplay(file, "TEST FAILED @ %t", $time);
                        $fdisplay(file, "Ref Flags32 %b", ref_flags32);
                        $fdisplay(file, "Ref Flags64 %b", ref_flags64);
                        $fdisplay(file, "  Out Ref_Model == Out DUT : %s", (dut_out64 == ref_result) ? "YES" : "NO");
                        $fdisplay(file, "Flag Ref_Model == Flag DUT : %s", (dut_flags == ref_flags) ? "YES" : "NO");

                        $fdisplay(file, "\nCTRL: %3s RM: %3s OpA: %g OpB: %g", 
                        ctrl_str[cov.ctrl == 7], rm_str[cov.rm], $bitstoreal(cov.op_a), $bitstoreal(cov.op_b));
                        $fdisplay(file, "                OpA: %s  %g", score.ToReadableBinary(cov.op_a, datatype), $bitstoreal(cov.op_a));
                        $fdisplay(file, "            DUT_OpA: %s  %g", score.ToReadableBinary(dut.opa_i, datatype), $bitstoreal(dut.opa_i));
                        $fdisplay(file, "                OpB: %s  %g", score.ToReadableBinary(cov.op_b, datatype), $bitstoreal(cov.op_b));
                        $fdisplay(file, "            DUT_OpB: %s  %g", score.ToReadableBinary(dut.opb_i, datatype), $bitstoreal(dut.opb_i));
                        $fdisplay(file, "            ExpDiff: %d", dut.align.exp_diff);
                        $fdisplay(file, "NotYet ShiftedMantA: %b", {1'b0, dut.align.prep_manta});
                        $fdisplay(file, "       ShiftedMantA: %b", {1'b0, dut.align.manta_o});
                        $fdisplay(file, "NotYet ShiftedMantB: %b", {1'b0, dut.align.prep_mantb});
                        $fdisplay(file, "       ShiftedMantB: %b", {1'b0, dut.align.mantb_o});
                        $fdisplay(file, "   Mant Subtraction: %b", dut.fp_sub_mode);
                        $fdisplay(file, "            MantSum: %b", dut.addsub_o_FN);
                        $fdisplay(file, "         SV MantSum: %b", (dut.align.manta_o > dut.align.mantb_o) ?
                                                                            ({1'b0, dut.align.manta_o} - {1'b0, dut.align.mantb_o}) :
                                                                            ({1'b0, dut.align.mantb_o} - {1'b0, dut.align.manta_o}));
                        $fdisplay(file, "        Unormalized: %b", dut.norm.unnormalized_i);
                        $fdisplay(file, "PreProc Unormalized: %b", dut.norm.prep_unnorm);
                        $fdisplay(file, "     Norm ZeroCount: %d", dut.norm.zero_count);
                        $fdisplay(file, "     Norm   Old Exp: %d", dut.norm.old_exp_i);
                        $fdisplay(file, "   Norm Shift Count: %d", dut.norm.shift_count);
                        $fdisplay(file, "    Aligner   Exp_o: %b", dut.aligned_exp_FN);
                        $fdisplay(file, "Normalizer Bshift_o: %b", dut.norm.norm_buf);
                        $fdisplay(file, "         Normalized: %b", dut.normalized_mant_NR);
                        $fdisplay(file, "            DUT Out: %s  %g", score.ToReadableBinary(dut_out64, datatype), $bitstoreal(dut_out64));
                        $fdisplay(file, "       RefModel_Out: %s  %g", score.ToReadableBinary(ref_result, datatype), $bitstoreal(ref_result));
                        $fdisplay(file, "          DUT Flags: %b", dut_flags);
                        $fdisplay(file, "     RefModel Flags: %b", ref_flags);
                                                                    
                        $fdisplay(file, "         Error Diff: %g", $bitstoreal(ref_result) - $bitstoreal(dut_out64));
                        $fdisplay(file, "  Binary Error Diff: %d", ref_result - dut_out64);
                    `endif

                    `ifdef ERROR
                        cov.print_cover();
                        $error("\n\nNOT EQUAL\n");
                    `endif
                end
                //////////////////////////////////////////////////////////////////////
                //                        END OF ASSERTION                          //
                //////////////////////////////////////////////////////////////////////
            end                         : REPEAT_LOOP

            case (i)
                0: $display("INTEGER DONE");
                1: $display("SINGLE DONE");
                2: $display("DOUBLE DONE");
                3: $display("ALL DONE\n");
            endcase

        end                             : FOR_LOOP

        `ifdef DETAILED_ERROR
            $fclose(file);
        `endif

        // $display("DInfA Count = %d", dinfa_count);
        // $display("DInfB Count = %d", dinfb_count);
        // $display("SInfA Count = %d", sinfa_count);
        // $display("SInfB Count = %d", sinfb_count);

        score.print_summary();
        cov.print_cover(MIN_COVER, 1);
        $finish();
    end

endmodule
