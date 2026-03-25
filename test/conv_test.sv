`timescale 1ns/100ps

import conv_cov_pkg::*;
import conv_score_pkg::*;
import param::*;
import typedefs::dataformat_t;
module conv_test;

    // Classes
    conv_cov cov = new();
    conv_score score = new();

    // DUT Signals
    bit [63:0] dut_out64;
    bit [3:0] dut_flags;

    // Reference Model Signals
    bit                     clk;
    bit                     rst_n = 0;
    bit [2:0][63:0]         bin64_ops_i;
    fpnew_pkg::roundmode_e  rnd_mode_i;
    fpnew_pkg::operation_e  op_i;
    bit                     op_mod_i;
    bit      [63:0]         ref_result64;
    bit      [63:0]         ref_result;
    bit                     in_valid_i;
    bit                     valid_o_dut;
    bit                     valid_o_64;
    fpnew_pkg::status_t     ref_flags64;
    bit       [3:0]         ref_flags;

    // For Display
    string ctrl_str[] = '{
        "INT_TO_SINGLE",
        "INT_TO_DOUBLE",
        "UINT_TO_SINGLE",
        "UINT_TO_DOUBLE",
        "SINGLE_TO_INT",
        "SINGLE_TO_UINT",
        "SINGLE_TO_DOUBLE",
        "DOUBLE_TO_INT",
        "DOUBLE_TO_UINT",
        "DOUBLE_TO_SINGLE"
    }; 
    string rm_str[5]    = '{"RNE", "RTZ", "RDN", "RUP", "RMM"}; 
    dataformat_t I_datatype;
    dataformat_t O_datatype;

    // Temporary Variables
    bit        isCorrect;
    bit [ 4:0] dut_ctrl;

    // Module Instances
    conv dut ( .op_a_i(cov.op_b),
               .ctrl_i(dut_ctrl),
               .rm_i(cov.rm),
               .out(dut_out64),
               .status_flags_o(dut_flags)
            );
    /*
        INSTANTIATE YOUR DUT HERE 
        Note:
            - Use the dut_ctrl variable as an input to ctrl_i of the dut
            - Use the dut_out64 variable as the output of the dut
            - Use the dut_flags variable as the flags output of the dut {invalid, overflow, underflow, inexact}

    */

    fpnew_pkg::fp_format_e src_fmt_i;
    fpnew_pkg::fp_format_e dst_fmt_i;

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
        .src_fmt_i(src_fmt_i),
        .dst_fmt_i(dst_fmt_i),
        .int_fmt_i(fpnew_pkg::INT32),
        .in_valid_i(in_valid_i),
        .result_o(ref_result64),
        .status_o(ref_flags64),
        .out_valid_o(valid_o_64)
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
            $dumpfile("conv.vcd");
            $dumpvars(0, dut);
        end
    `endif

    int i;
    int file;

    bit [ 3:0] ctrl;
    bit [63:0] op64_i;
    event rand_done;
    event ctrl_decode;
    event valid_actout;
    event valid_expout;
    event assert_done;

    /********************************************************************************************************************************************
                                                                STIMULI
    ********************************************************************************************************************************************/
    initial begin

        rst_n = 0;
        @(posedge clk); 
        rst_n = 1; 
        @(posedge clk);

        for (i = 0; i < 4; i++) begin   : FOR_LOOP

            cov.constraint_mode(0);
            case (i)
                0 : cov.int_only.constraint_mode(1);
                1 : cov.s_only.constraint_mode(1);
                2 : cov.d_only.constraint_mode(1);
                3 : cov.all.constraint_mode(1);
                4 : cov.f2i_s.constraint_mode(1);       
            endcase

            repeat (TESTNUM) begin           : REPEAT_LOOP
                in_valid_i = 0;
                @(posedge clk);
                @(posedge clk);
                
                void'(cov.randomize()); 
                -> rand_done;
                `ifdef EVENT_DISP $display("RandDone"); `endif

                @(ctrl_decode);
                ctrl = cov.ctrl;
                // Some Reference Model Input Signal
                if (cov.ctrl inside {[4:6]}) begin
                    op64_i      = {{32{1'b1}}, cov.op_b[63], cov.op_b[59:52], cov.op_b[51 -: 23]};
                    bin64_ops_i = '{op64_i, op64_i, op64_i};
                end
                else begin
                    bin64_ops_i = '{cov.op_b, cov.op_b, cov.op_b};
                end

                rnd_mode_i = fpnew_pkg::roundmode_e'(cov.rm);
                case (cov.ctrl) inside
                    6, 9    : op_i = fpnew_pkg::F2F;
                    4,5,7,8 : op_i = fpnew_pkg::F2I;
                    [0:3]   : op_i = fpnew_pkg::I2F;
                    default : op_i = fpnew_pkg::F2F;
                endcase

                case (cov.ctrl)
                    0, 1, 4, 7: op_mod_i = 0;
                    2, 3, 5, 8: op_mod_i = 1; 
                    default: op_mod_i = 0;
                endcase

                case (cov.ctrl) inside
                    [4:6]   : src_fmt_i = fpnew_pkg::FP32;
                    [7:9]   : src_fmt_i = fpnew_pkg::FP64;
                    default: src_fmt_i = fpnew_pkg::FP64;
                endcase

                case (cov.ctrl)
                    0, 2, 9 : dst_fmt_i = fpnew_pkg::FP32;
                    1, 3, 6 : dst_fmt_i = fpnew_pkg::FP64;
                    default: dst_fmt_i = fpnew_pkg::FP64;
                endcase

                in_valid_i = 1;

                // // Delay to allow the reference model to process the inputs
                @(posedge clk);
                @(posedge clk);
                -> valid_actout;

                `ifdef EVENT_DISP $display("ValidActOut"); `endif

                @(assert_done);

            end                         : REPEAT_LOOP

            case (i)
                0 : $display("INTEGER DONE");
                1 : $display("SINGLE DONE");
                2 : $display("DOUBLE DONE");
                3 : $display("ALL DONE");
            endcase

        end                             : FOR_LOOP

        `ifdef DETAILED_ERROR
            $fclose(file);
        `endif
        @(posedge clk);
        @(posedge clk);
        score.print_summary();
        cov.print_cover(MIN_COVER, 0);
        $finish();
    end

    bit [63:0] sample64;
    initial begin
        forever begin
            @(valid_expout);

            // Tallies the error output
            score.check(cov.ctrl, isCorrect);

            // Samples the inputs for functional coverage
            // cov.sample(dut_out64, dut_flags);

            sample64 = cov.ctrl inside {0, 2, 9} ? {ref_result64[31], 3'd0, ref_result64[30:23], ref_result64[22:0], 29'd0} : ref_result64;
            cov.sample(sample64, dut_flags);

        end
    end

    /********************************************************************************************************************************************
                                                                EXPECTED VALUE
    ********************************************************************************************************************************************/
    initial begin
        forever begin
            @(valid_actout);
            // GET EXPECTED OUTPUT
            ref_result      = cov.ctrl inside {0, 2, 9} ? {ref_result64[31], 3'd0, ref_result64[30:23], ref_result64[22:0], 29'd0} : ref_result64;
            ref_flags       = {ref_flags64.NV, ref_flags64.OF, ref_flags64.UF, ref_flags64.NX};

            // PRE-ASSERTION DATA FORMATTING
            case (cov.ctrl) inside
                [0:3] : begin
                    I_datatype        = INT_WITH_UNDERSCORE;
                end
                [4:6]: begin
                    I_datatype        = SINGLE_WITH_UNDERSCORE;
                end
                [7:9] : begin
                    I_datatype        = DOUBLE_WITH_UNDERSCORE;
                end
            endcase

            case (cov.ctrl)
                4, 5, 7, 8 : begin
                    O_datatype        = INT_WITH_UNDERSCORE;
                end
                0, 2, 9: begin
                    $fdisplay(file, "         Shifter_In: %b", dut.shifter.in);
                    $fdisplay(file, "        Shifter_Out: %b", dut.shifter.out);
                    $fdisplay(file, "           AddSub_A: %b", dut.exp_addsub.opa_i);                    
                    $fdisplay(file, "           AddSub_B: %b", dut.exp_addsub.opb_i);
                    $fdisplay(file, "         AddSub_Out: %b", dut.exp_addsub.out);
                    O_datatype        = SINGLE_WITH_UNDERSCORE;
                end
                1, 3, 6 : begin
                    O_datatype        = DOUBLE_WITH_UNDERSCORE;
                end
            endcase

            // Checks if the DUT output == Reference Model Output
            case (cov.ctrl)
                4, 5, 7, 8: isCorrect = (dut_out64[31:0] == ref_result64[31:0]) && (dut_flags == ref_flags);
                0, 2, 9   : isCorrect = ({dut_out64[63], dut_out64[59:52], dut_out64[51 -: 23]} == ref_result64[31:0]) && (dut_flags == ref_flags);
                1, 3, 6   : isCorrect = (dut_out64 == ref_result64) && (dut_flags == ref_flags);
            endcase
            -> valid_expout;
            `ifdef EVENT_DISP $display("ValidExpOut"); `endif
        end
    end


    /********************************************************************************************************************************************
                                                                    ASSERTION
    ********************************************************************************************************************************************/
    bit assert_signal;
    initial begin

        file = $fopen("test/tb_results/conv.txt");
        $timeformat(-9, 2, " ns", 15);

        forever begin
            @(valid_expout);
            assert_signal = 1;

            assert( isCorrect ) begin
            end
            else begin
                score.print_error(I_datatype, cov.ctrl, cov.rm, cov.op_a, cov.op_b, dut_out64, ref_result, dut_flags, ref_flags);

                `ifdef DETAILED_ERROR
                    $fdisplay(file, "\nTEST FAILED @ %t", $time);
                    $fdisplay(file, "Ref Flags64 %b", ref_flags64);
                    $fdisplay(file, "  Out Ref_Model == Out DUT : %s", (dut_out64 == ref_result) ? "YES" : "NO");
                    $fdisplay(file, "Flag Ref_Model == Flag DUT : %s", (dut_flags == ref_flags) ? "YES" : "NO");

                    $fdisplay(file, "\nCTRL: %-s %b RM: %3s OpA: %g OpB: %g", 
                    ctrl_str[cov.ctrl], dut_ctrl, rm_str[cov.rm], $bitstoreal(cov.op_b), $bitstoreal(cov.op_b));
                    $fdisplay(file, "                OpI: %s  %g", score.ToReadableBinary(cov.op_b, I_datatype), $bitstoreal(cov.op_b));

                    $fdisplay(file, "               Sign: %b", dut.sign);
                    $fdisplay(file, "           Exponent: %b", dut.exp_in);
                    $fdisplay(file, "           Mantissa: %b", dut.mantissa);
                    $fdisplay(file, "         Shifter_In: %b", dut.shifter.in);
                    $fdisplay(file, "        Shifter_Out: %b", dut.shifter.out);
                    $fdisplay(file, "           AddSub_A: %b", dut.exp_addsub.opa_i);                    
                    $fdisplay(file, "           AddSub_B: %b", dut.exp_addsub.opb_i);
                    $fdisplay(file, "         AddSub_Out: %b", dut.exp_addsub.out);
                    $fdisplay(file, "        IntRound_In: %b", dut.rounder.op_a_i);
                    $fdisplay(file, "       IntRound_Out: %b", dut.rounder.out_o);
                    $fdisplay(file, "       IntRound_NX: %b", dut.rounder.nx_o);
                    //$fdisplay(file, "          Round_Exp: %b", dut.round.old_exp_i);
                    //$fdisplay(file, "     Round_Mantissa: %b", dut.round.unrounded_i);
                    //$fdisplay(file, "          Round_Out: %b", dut.round.fp_o);
                    //$fdisplay(file, "            Norm_In: %b", dut.norm.unnormalized_i);
                    //$fdisplay(file, "           Norm_Out: %b", dut.norm.normalized_o);                    

                    $fdisplay(file, "            DUT Out: %s  %g", score.ToReadableBinary(dut_out64, O_datatype), $bitstoreal(dut_out64));
                    $fdisplay(file, "       RefModel_Out: %s  %g", score.ToReadableBinary(ref_result, O_datatype), $bitstoreal(ref_result));
                    $fdisplay(file, "          DUT Flags: %b", dut_flags);
                    $fdisplay(file, "     RefModel Flags: %b", ref_flags);
                                                                
                    $fdisplay(file, "         Error Diff: %g", $bitstoreal(ref_result) - $bitstoreal(dut_out64));
                    $fdisplay(file, "  Binary Error Diff: %d", ref_result - dut_out64);
                `elsif MUL_SIM
                    $display("\nTEST FAILED @ %t", $time);
                    $display("Ref Flags64 %b", ref_flags64);
                    $display("  Out Ref_Model == Out DUT : %s", (dut_out64 == ref_result) ? "YES" : "NO");
                    $display("Flag Ref_Model == Flag DUT : %s", (dut_flags == ref_flags) ? "YES" : "NO");
                    $display("\nCTRL: %-s %b RM: %3s OpA: %g OpB: %g", 
                    ctrl_str[cov.ctrl], dut_ctrl, rm_str[cov.rm], $bitstoreal(cov.op_b), $bitstoreal(cov.op_b));
                    $display("                OpI: %s  %g", score.ToReadableBinary(cov.op_b, I_datatype), $bitstoreal(cov.op_b));
                    $display("            DUT Out: %s  %g", score.ToReadableBinary(dut_out64, O_datatype), $bitstoreal(dut_out64));
                    $display("       RefModel_Out: %s  %g", score.ToReadableBinary(ref_result, O_datatype), $bitstoreal(ref_result));
                    $display("          DUT Flags: %b", dut_flags);
                    $display("     RefModel Flags: %b", ref_flags);
                                        
                    $display("         Error Diff: %g", $bitstoreal(ref_result) - $bitstoreal(dut_out64));
                    $display("  Binary Error Diff: %d", ref_result - dut_out64);
                `endif

                `ifdef ERROR
                    cov.print_cover();
                    $error("\n\nNOT EQUAL\n");
                `endif
            end
            @(posedge clk);
            assert_signal = 0;
            -> assert_done;
            `ifdef EVENT_DISP $display("AssertDone"); `endif
        end
    end

    /********************************************************************************************************************************************
                                                        COV.CTRL TO DUT_CTRL DECODER
    ********************************************************************************************************************************************/
    initial begin
        forever begin
            @(rand_done);
            case (cov.ctrl)
                0 : dut_ctrl = 5'b10_000;
                1 : dut_ctrl = 5'b10_001;
                2 : dut_ctrl = 5'b10_010;
                3 : dut_ctrl = 5'b10_011;
                4 : dut_ctrl = 5'b10_100;
                5 : dut_ctrl = 5'b10_101;
                6 : dut_ctrl = 5'b11_000;
                7 : dut_ctrl = 5'b10_110;
                8 : dut_ctrl = 5'b10_111;
                9 : dut_ctrl = 5'b11_001;
                default: dut_ctrl = 5'b10_000;
            endcase
            -> ctrl_decode;
            `ifdef EVENT_DISP $display("CtrlDecode"); `endif
        end
    end

endmodule
