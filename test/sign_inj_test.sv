`timescale 1ns/100ps

import sign_inj_cov_pkg::*;
import sign_inj_score_pkg::*;
import param::*;
import typedefs::dataformat_t;
module sign_inj_test;

    /***********************************************************************
    
                                    COMMAND
        Compile
            verilator --binary -j 10 --top-module sign_inj_test --assert -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-ASCRANGE -Wno-TIMESCALEMOD -Wno-UNSIGNED -Wno-PINMISSING -Wno-UNOPTFLAT +define+TRIAL_TEST+DETAILED_ERROR $(bender script verilator)

        Run
            obj_dir/Vsign_inj_test

        NOTE:
            Make sure to instantiate the dut first in line 63. Refer to the notes for the instructions.

    ***********************************************************************/

    // Classes
    sign_inj_cov cov = new();
    sign_inj_score score = new();

    // DUT Signals
    bit [ 4:0] dut_ctrl;
    bit [63:0] dut_out64;
    bit [31:0] dut_out32;
    bit        dut_nv;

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
    bit                     ref_nv;

    // For Display
    dataformat_t datatype;

    // Temporary Variables
    bit      [31:0]         singleA_bin;
    bit      [31:0]         singleB_bin;
    bit                     isCorrect;

    // Module Instances
    // INSTANTIATE THE DUT
    // Assign the ctrl_i of the dut to the dut_ctrl signal of the tb
    // Assign the output of the dut to the dut_out64 signal of the tb
    // the invalid flag will be assigned to the variable "dut_nv"

    sign_inj dut (
        .opa_i (cov.op_a),
        .opb_i (cov.op_b),
        .ctrl_i (dut_ctrl),
        .out (dut_out64),
        .nv_o (dut_nv)
        );



    fpnew_top #(
        .Features       ( fpnew_pkg::RV64D          ),
        .Implementation ( fpnew_pkg::DEFAULT_NOREGS ),
        .TagType        ( logic                     )
    ) ref_mod64 (
        .clk_i(clk),
        .rst_ni(rst_n),
        .operands_i(bin64_ops_i),
        .rnd_mode_i(rnd_mode_i),
        .op_i(fpnew_pkg::SGNJ),
        .op_mod_i(0),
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
        .op_i(fpnew_pkg::SGNJ),
        .op_mod_i(0),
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
            $dumpfile("sign_inj.vcd");
            $dumpvars(0, dut);
        end
    `endif

    initial begin

        int file = $fopen("test/tb_results/sign_inj.txt");
        $timeformat(-9, 2, " ns", 15);
        #1; rst_n = 1;

        for (int i = 0; i < 3; i++) begin   : FOR_LOOP
            
            cov.constraint_mode(0);

            case (i)
                0 : begin
                    cov.s_only.constraint_mode(1);
                end
                1 : begin
                    cov.d_only.constraint_mode(1);
                end
                2 : begin
                    cov.all.constraint_mode(1);       
                end
            endcase
            
           repeat (TESTNUM) begin           : REPEAT_LOOP
                in_valid_i = 0;

                void'(cov.randomize()); 

                case (cov.ctrl)
                    0 : dut_ctrl = 5'b00_111;
                    1 : dut_ctrl = 5'b00_110;
                    2 : dut_ctrl = 5'b00_101;
                    3 : dut_ctrl = 5'b01_111;
                    4 : dut_ctrl = 5'b01_110;
                    5 : dut_ctrl = 5'b01_101;
                    default: dut_ctrl = 5'b00_101;
                endcase

                #1;
                // Double Operands
                bin64_ops_i = '{$realtobits(1.0), cov.op_b, cov.op_a};

                // Single Operands
                singleA_bin = {cov.op_a[63], cov.op_a[52 +: 8], cov.op_a[51 -: 23]};
                singleB_bin = {cov.op_b[63], cov.op_b[52 +: 8], cov.op_b[51 -: 23]};
                bin32_ops_i = '{32'h3F800000, singleB_bin, singleA_bin};

                // Some Reference Model Input Signal
                case (cov.ctrl[2:0])
                    0, 3: rnd_mode_i = fpnew_pkg::RNE;
                    1, 4: rnd_mode_i = fpnew_pkg::RTZ;
                    2, 5: rnd_mode_i = fpnew_pkg::RDN;
                    default: rnd_mode_i = fpnew_pkg::RNE;
                endcase
                
                in_valid_i = 1;

                // Delay to allow the reference model to process the inputs
                repeat (6) @(posedge clk);

                // PRE-ASSERTION DATA FORMATTING
                case (cov.ctrl) inside
                    [0:2]: begin
                        ref_result  = {ref_result32[31], 3'd0, ref_result32[30 -: 8], ref_result32[22:0], 29'd0};
                        ref_nv      = ref_flags32.NV;
                        dut_out32   = {dut_out64[63], dut_out64[59 -: 8], dut_out64[51 -: 23]};
                        datatype    = SINGLE_WITH_UNDERSCORE;
                    end
                    [3:5]: begin
                        ref_result  = ref_result64;
                        ref_nv      = ref_flags64.NV;
                        datatype    = DOUBLE_WITH_UNDERSCORE;
                    end
                endcase

                // Checks if the DUT output == Reference Model Output
                case (cov.ctrl) inside
                    [0:2]: isCorrect = (dut_out32 == ref_result32) && (dut_nv == ref_nv);
                    [3:5]: isCorrect = (dut_out64 == ref_result64) && (dut_nv == ref_nv);
                endcase

                // Tallies the error output
                score.check(cov.ctrl, isCorrect);

                // Samples the inputs for functional coverage
                cov.sample(dut_out64, dut_nv);


                //////////////////////////////////////////////////////////////////////
                //                           ASSERTION                              //
                //////////////////////////////////////////////////////////////////////
                assert( isCorrect ) begin
                end

                else begin
                    // score.print_error(datatype, cov.ctrl, cov.rm, cov.op_a, cov.op_b, dut_out64, ref_result, dut_nv, ref_nv);

                    `ifdef DETAILED_ERROR
                        $fdisplay(file, "\nTEST FAILED @ %t", $time);
                        $fdisplay(file, "Ref Flags32 %b", ref_flags32);
                        $fdisplay(file, "Ref Flags64 %b", ref_flags64);
                        $fdisplay(file, "  Out Ref_Model == Out DUT : %s", (dut_out64 == ref_result) ? "YES" : "NO");
                        $fdisplay(file, "Flag Ref_Model == Flag DUT : %s", (dut_nv == ref_nv) ? "YES" : "NO");

                        $fdisplay(file, "\nCTRL: %d OpA: %g OpB: %g", cov.ctrl, $bitstoreal(cov.op_a), $bitstoreal(cov.op_b));
                        $fdisplay(file, "                OpA: %s  %g", score.ToReadableBinary(cov.op_a, datatype), $bitstoreal(cov.op_a));
                        $fdisplay(file, "                OpB: %s  %g", score.ToReadableBinary(cov.op_b, datatype), $bitstoreal(cov.op_b));
                        $fdisplay(file, "             Sign_B: %b", dut.sign_b);
                        if (cov.ctrl inside {[3:5]}) begin
                            $fdisplay(file, "            DUT Out: %s  %g", score.ToReadableBinary(dut_out64, datatype), $bitstoreal(dut_out64));
                            $fdisplay(file, "       RefModel_Out: %s  %g", score.ToReadableBinary(ref_result, datatype), $bitstoreal(ref_result));
                        end
                        else begin
                            $fdisplay(file, "            DUT Out: %s", printFP32(dut_out32));
                            $fdisplay(file, "       RefModel_Out: %s", printFP32(ref_result32));  
                        end
                        $fdisplay(file, "          DUT Flags: %b", dut_nv);
                        $fdisplay(file, "     RefModel Flags: %b", ref_nv);
                                                                    
                        $fdisplay(file, "         Error Diff: %g", $bitstoreal(ref_result) - $bitstoreal(dut_out64));
                        $fdisplay(file, "  Binary Error Diff: %d", ref_result - dut_out64);
                    `else
                        $display("\nTEST FAILED @ %t", $time);
                        $display("Ref Flags32 %b", ref_flags32);
                        $display("Ref Flags64 %b", ref_flags64);
                        $display("  Out Ref_Model == Out DUT : %s", (dut_out64 == ref_result) ? "YES" : "NO");
                        $display("Flag Ref_Model == Flag DUT : %s", (dut_nv == ref_nv) ? "YES" : "NO");

                        $display("\nCTRL: %d OpA: %g OpB: %g", cov.ctrl, $bitstoreal(cov.op_a), $bitstoreal(cov.op_b));
                        $display("                OpA: %s  %g", score.ToReadableBinary(cov.op_a, datatype), $bitstoreal(cov.op_a));
                        $display("                OpB: %s  %g", score.ToReadableBinary(cov.op_b, datatype), $bitstoreal(cov.op_b));
                        if (cov.ctrl inside {[3:5]}) begin
                            $display("            DUT Out: %s  %g", score.ToReadableBinary(dut_out64, datatype), $bitstoreal(dut_out64));
                            $display("       RefModel_Out: %s  %g", score.ToReadableBinary(ref_result, datatype), $bitstoreal(ref_result));
                        end
                        else begin
                            $display("            DUT Out: %s", printFP32(dut_out32));
                            $display("       RefModel_Out: %s", printFP32(ref_result32));  
                        end
                        $display("          DUT Flags: %b", dut_nv);
                        $display("     RefModel Flags: %b", ref_nv);
                                                                    
                        $display("         Error Diff: %g", $bitstoreal(ref_result) - $bitstoreal(dut_out64));
                        $display("  Binary Error Diff: %d", ref_result - dut_out64);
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
                0: $display("SINGLE DONE");
                1: $display("DOUBLE DONE");
                2: $display("ALL DONE\n");
            endcase

        end                             : FOR_LOOP

        `ifdef DETAILED_ERROR
            $fclose(file);
        `endif

        score.print_summary();
        cov.print_cover(MIN_COVER, 0);
        $finish();
    end

    function string printFP32(input bit [31:0] in);
        return $sformatf("%b_%b_%b", in[31], in[30:23], in[22:0]);
    endfunction

endmodule
