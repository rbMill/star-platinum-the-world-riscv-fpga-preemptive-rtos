`timescale 1ns/100ps

`ifdef VERILATOR
    `include "include/param.sv"
    `include "include/typedefs.sv"
    `include "src/alu_operators/uni_div.sv"
    `include "test/func_coverage/uni_div_cov_pkg.sv"
    `include "test/scoreboard/uni_div_score_pkg.sv"
`endif

import uni_div_cov_pkg::*;
import uni_div_score_pkg::*;
import param::*;
import randomizer_pkg::*;
import typedefs::dataformat_t;
module uni_div_test;
    
    `ifdef GRS24
        localparam GRSW = 24;
    `elsif GRS23
        localparam GRSW = 23;
    `elsif GRS22
        localparam GRSW = 22;
    `elsif GRS21
        localparam GRSW = 21;
    `elsif GRS11
        localparam GRSW = 11;
    `else
        localparam GRSW = 25;
    `endif

    `ifdef MAX_IP2
        localparam MAX_I = 9;
    `elsif MAX_IP3
        localparam MAX_I = 10;
    `else
        localparam MAX_I = 8;
    `endif

    // int udiv_count;
    // int urem_count;
    // int sdiv_count;
    // int srem_count;

    // Classes
    uni_div_cov cov = new();
    uni_div_score score = new();

    logic        clk;
    logic        in_valid_i;
    logic        ack_i;
    rm_t         rm_i;
    logic [63:0] quo_o;
    logic [31:0] rem_o;
    logic [ 2:0] dut_flags;
    logic        valid_o;

    // logic [31:0] int_exp_quo;
    // logic [31:0] int_exp_rem;
    // logic [31:0] int_act_quo;
    // logic [31:0] int_act_rem;

    // For Display
    string ctrl_str[2]  = '{"DIV", "REM"}; 
    string rm_str[5]    = '{"RNE", "RTZ", "RDN", "RUP", "RMM"}; 
    dataformat_t datatype;

    // Temporary Variables
    bit [31:0] singleA_bin;
    bit [31:0] singleB_bin;
    bit        isCorrect;

    bit [63:0] dut_out64;
    bit [31:0] dut_out32;
    uni_div #(.GRS_WIDTH(GRSW), .MAX_ITER(MAX_I)) dut (
        .clk(clk),
        .en(in_valid_i),
        .ack_i(ack_i),
        .opa_i(cov.op_a),
        .opb_i(cov.op_b),
        .ctrl_i(cov.ctrl),
        .rm_i(cov.rm),
        .quo_o(quo_o),
        .rem_o(rem_o),
        .flags_o(dut_flags),
        .valid_o(valid_o)
    );

    logic               rst_n;
    logic [1:0][63:0]   bin64_ops_i;
    fpnew_pkg::status_t ref_flags64;
    bit      [63:0]     ref_result64;
    bit      [63:0]     ref_result;
    bit      [ 2:0]     ref_flags;
    bit                 out_valid_o_64;
    fpnew_divsqrt_th_64_multi ref_mod64 (
        .clk_i(clk),
        .rst_ni(rst_n),
        .operands_i(bin64_ops_i),
        .rnd_mode_i(rm_i),
        .op_i(fpnew_pkg::DIV),
        .dst_fmt_i(fpnew_pkg::fp_format_e'(1)),
        .in_valid_i(in_valid_i),
        .result_o(ref_result64),
        .status_o(ref_flags64),
        .out_valid_o(out_valid_o_64)
    );

    logic [1:0][63:0]   bin32_ops_i;
    bit   [31:0]        ref_result32;
    fpnew_pkg::status_t ref_flags32;
    bit                 out_valid_o_32;
    fpnew_divsqrt_th_64_multi #(.FpFmtConfig(5'b01000))
        ref_mod32 
    (
        .clk_i(clk),
        .rst_ni(rst_n),
        .operands_i(bin32_ops_i),
        .rnd_mode_i(rm_i),
        .op_i(fpnew_pkg::DIV),
        .in_valid_i(in_valid_i),
        .result_o(ref_result32),
        .status_o(ref_flags32),
        .out_valid_o(out_valid_o_32)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    `ifdef VCD
        initial begin
            $dumpfile("uni_div.vcd");
            $dumpvars(0, dut);
        end
    `endif

    int file;
    initial begin

            file = $fopen("test/tb_results/uni_div.txt");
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
                rst_n      = 0;
                @(negedge clk);
                rst_n      = 1;
                @(negedge clk);
                in_valid_i = 0;
                ack_i      = 0;
                void'(cov.randomize()); 
                // void'(cov.manual_randomize(i)); 

                @(negedge clk);
                // Double Operands
                bin64_ops_i = '{cov.op_b, cov.op_a};

                // Single Operands
                singleA_bin = {cov.op_a[63], cov.op_a[52 +: 8], cov.op_a[51 -: 23]};
                singleB_bin = {cov.op_b[63], cov.op_b[52 +: 8], cov.op_b[51 -: 23]};
                bin32_ops_i = '{singleB_bin, singleA_bin};

                // Some Reference Model Input Signal
                rm_i = fpnew_pkg::roundmode_e'(cov.rm);
                in_valid_i = 1;

                // Delay to allow the reference model to process the inputs
                while (((!out_valid_o_64 && cov.ctrl == 6) || (!out_valid_o_32 && cov.ctrl == 4)) || !valid_o) @(negedge clk);
                @(negedge clk);
                @(negedge clk);
                ack_i = 1;
                @(negedge clk);
                in_valid_i = 0;
                `ifdef PRINT_UF
                    // Prints whenever underflow is encountered
                    if (dut_flags[1]) begin
                        $display("UNDERFLOW -> DUT: %b REF: %b", dut_flags, ref_flags);
                    end
                `endif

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

        score.print_summary();
        cov.print_cover(MIN_COVER, 0);
        // $display("SDiv: %d", sdiv_count);
        // $display("SRem: %d", srem_count);
        // $display("UDiv: %d", udiv_count);
        // $display("URem: %d", urem_count);
        $finish();
    end

    logic asserted;
    logic signed [12:0] exp_diff;
    initial begin
        $timeformat(-9, 2, " ns", 15);
        forever begin
            @(posedge clk);
            asserted = 0;
            if (((cov.ctrl inside {[0:3]} && cov.intB != 0 && valid_o) || 
                 (cov.ctrl == 4 && |singleB_bin[30:0] && out_valid_o_32 && valid_o) || 
                 (cov.ctrl == 6 && |bin64_ops_i[1][62:0] && out_valid_o_64 && valid_o))) begin
                @(posedge clk);
                // PRE-ASSERTION DATA FORMATTING
                case (cov.ctrl)
                    0   : begin
                        ref_result      = $signed(cov.intA) / $signed(cov.intB);
                        datatype        = INT_WITH_UNDERSCORE;
                        dut_out64       = quo_o[31:0];
                        // sdiv_count++;
                    end
                    1   : begin
                        ref_result      = $signed(cov.intA) % $signed(cov.intB);
                        datatype        = INT_WITH_UNDERSCORE;
                        dut_out64       = rem_o[31:0];
                        // srem_count++;
                    end
                    2   : begin
                        ref_result      = $unsigned(cov.intA) / $unsigned(cov.intB);
                        datatype        = INT_WITH_UNDERSCORE;
                        dut_out64       = quo_o[31:0];
                        // udiv_count++;
                    end
                    3   : begin
                        ref_result      = $unsigned(cov.intA) % $unsigned(cov.intB);
                        datatype        = INT_WITH_UNDERSCORE;
                        dut_out64       = rem_o[31:0];
                        // urem_count++;
                    end
                    4: begin
                        ref_result      = {ref_result32[31], 3'd0, ref_result32[30 -: 8], ref_result32[22:0], 29'd0};
                        ref_flags       = {ref_flags32.OF, ref_flags32.UF, ref_flags32.NX};
                        dut_out32       = {quo_o[63], quo_o[59 -: 8], quo_o[51 -: 23]};
                        dut_out64       = quo_o;
                        datatype        = SINGLE_WITH_UNDERSCORE;
                    end
                    6: begin
                        ref_result      = ref_result64;
                        ref_flags       = {ref_flags64.OF, ref_flags64.UF, ref_flags64.NX};
                        datatype        = DOUBLE_WITH_UNDERSCORE;
                        dut_out64       = quo_o;
                    end
                endcase

                // Checks if the DUT output == Reference Model Output
                case (cov.ctrl)
                    0, 2: isCorrect = ref_result[31:0] == dut_out64[31:0];
                    1, 3: isCorrect = ref_result[31:0] == dut_out64[31:0];
                    4   : isCorrect = (dut_out32 == ref_result32) && (dut_flags == ref_flags);
                    6   : isCorrect = (dut_out64 == ref_result64) && (dut_flags == ref_flags);
                endcase

                // Tallies the error output
                score.check(cov.ctrl, isCorrect);

                // Samples the inputs for functional coverage
                cov.sample(dut_out64, dut_flags);

                asserted = 1;

                //////////////////////////////////////////////////////////////////////
                //                           ASSERTION                              //
                //////////////////////////////////////////////////////////////////////
                assert( isCorrect ) begin
                end

                else begin
                    // score.print_error(datatype, cov.ctrl, cov.rm, cov.op_a, cov.op_b, dut_out64, ref_result, dut_flags, ref_flags);
                    exp_diff = 12'(cov.op_a[62:52]) - 12'(cov.op_b[62:52]);
                    exp_diff += 13'(1023);
                    `ifdef DETAILED_ERROR
                        $fdisplay(file, "\n\nTEST FAILED at %t", $time);
                        $fdisplay(file, "Ref Flags32 %b", ref_flags32);
                        $fdisplay(file, "Ref Flags64 %b", ref_flags64);
                        $fdisplay(file, "  Out Ref_Model == Out DUT : %s", (dut_out64 == ref_result) ? "YES" : "NO");
                        $fdisplay(file, "Flag Ref_Model == Flag DUT : %s", (dut_flags == ref_flags) ? "YES" : "NO");

                        $fdisplay(file, "\nCTRL: %d %3s RM: %3s OpA: %g OpB: %g", cov.ctrl,
                        ctrl_str[cov.ctrl == 7], rm_str[cov.rm], $bitstoreal(cov.op_a), $bitstoreal(cov.op_b));
                        $fdisplay(file, "                OpA: %s  %g", score.ToReadableBinary(cov.op_a, datatype), $bitstoreal(cov.op_a));
                        $fdisplay(file, "                OpB: %s  %g", score.ToReadableBinary(cov.op_b, datatype), $bitstoreal(cov.op_b));
                        $fdisplay(file, " SV Exp Diff + Bias: %b  %d", exp_diff, exp_diff);
                        $fdisplay(file, "            DUT Out: %s  %g", score.ToReadableBinary(dut_out64, datatype), $bitstoreal(dut_out64));
                        $fdisplay(file, "       RefModel_Out: %s  %g", score.ToReadableBinary(ref_result, datatype), $bitstoreal(ref_result));
                        $fdisplay(file, "          DUT Flags: %b", dut_flags);
                        $fdisplay(file, "     RefModel Flags: %b", ref_flags);
                                                                    
                        $fdisplay(file, "         Error Diff: %g", $bitstoreal(ref_result) - $bitstoreal(dut_out64));
                        $fdisplay(file, "  Binary Error Diff: %d", ref_result - dut_out64);
                    `endif
                    `ifdef MUL_SIM
                        $display("\n\nTEST FAILED at %t", $time);
                        $display("Ref Flags32 %b", ref_flags32);
                        $display("Ref Flags64 %b", ref_flags64);
                        $display("  Out Ref_Model == Out DUT : %s", (dut_out64 == ref_result) ? "YES" : "NO");
                        $display("Flag Ref_Model == Flag DUT : %s", (dut_flags == ref_flags) ? "YES" : "NO");

                        $display("\nCTRL: %d", cov.ctrl);
                        $display("CTRL: %3s RM: %3s OpA: %g OpB: %g", 
                        ctrl_str[cov.ctrl == 7], rm_str[cov.rm], $bitstoreal(cov.op_a), $bitstoreal(cov.op_b));
                        $display("                OpA: %s  %g", score.ToReadableBinary(cov.op_a, datatype), $bitstoreal(cov.op_a));
                        $display("                OpB: %s  %g", score.ToReadableBinary(cov.op_b, datatype), $bitstoreal(cov.op_b));
                        $display(" SV Exp Diff + Bias: %b  %d", exp_diff, exp_diff);
                        $display("            DUT Out: %s  %g", score.ToReadableBinary(dut_out64, datatype), $bitstoreal(dut_out64));
                        $display("            Exp_Out: %s  %g", score.ToReadableBinary(ref_result, datatype), $bitstoreal(ref_result));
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

                //////////////////////////////////////////////////////////////////////
                //                        END OF ASSERTION                          //
                //////////////////////////////////////////////////////////////////////   
                @(posedge clk);
            end
        end
    end


    // initial begin
    //     repeat (TESTNUM) begin
    //         int_act_quo = 0;
    //         int_act_rem = 0;
    //         en          = 0;
    //         ack_i       = 0;
    //         ctrl_i      = $urandom % 4;
    //         if (&ctrl_i[2:1]) begin
    //             opa_i   = {2{$urandom}};
    //             opb_i   = {2{$urandom}};
    //         end
    //         else begin
    //             opa_i   = {$urandom};
    //             opb_i   = {$urandom};
    //         end
    //         rm_i    = rm_t'($urandom);

    //         if (ctrl_i[1]) begin
    //             int_exp_quo = $unsigned(opa_i[31:0]) / $unsigned(opb_i[31:0]);
    //             int_exp_rem = $unsigned(opa_i[31:0]) % $unsigned(opb_i[31:0]);
    //         end
    //         else begin
    //             int_exp_quo = $signed(opa_i[31:0]) / $signed(opb_i[31:0]);
    //             int_exp_rem = $signed(opa_i[31:0]) % $signed(opb_i[31:0]);
    //         end
            
    //         @(negedge clk);
    //         en          = 1;

    //         repeat (10) @(negedge clk);
    //         if (ctrl_i[1]) begin
    //             int_act_quo = $unsigned(quo_o[31:0]);
    //             int_act_rem = $unsigned(rem_o);
    //         end
    //         else begin
    //             int_act_quo = $signed(quo_o[31:0]);
    //             int_act_rem = $signed(rem_o);
    //         end
    //         @(negedge clk);
    //         ack_i = 1;
    //         @(negedge clk);
    //     end
    //     $finish();
    // end

    // logic isCorrect;
    // initial begin
    //     forever begin
    //         @(posedge clk);
    //         if (ack_i) begin
    //             assert ((int_act_quo == int_exp_quo) && (int_act_rem == int_exp_rem)) begin
    //             end
    //             else begin
    //                 $display("TEST FAILED");
    //                 $display("   OpA: %0d", ctrl_i[1] ? $unsigned(opa_i[31:0]) : $signed(opa_i[31:0]));
    //                 $display("   OpB: %0d", ctrl_i[1] ? $unsigned(opb_i[31:0]) : $signed(opb_i[31:0]));
    //                 $display("  Ctrl: %b", ctrl_i);
    //                 $display("ActQuo: %0d", ctrl_i[1] ? $unsigned(int_act_quo) : $signed(int_act_quo));
    //                 $display("ActRem: %0d", ctrl_i[1] ? $unsigned(int_act_rem) : $signed(int_act_rem));
    //                 $display("ExpQuo: %0d", ctrl_i[1] ? $unsigned(int_exp_quo) : $signed(int_exp_quo));
    //                 $display("ExpRem: %0d", ctrl_i[1] ? $unsigned(int_exp_rem) : $signed(int_exp_rem));
    //                 $error("\nTEST FAILED\n");
    //             end
    //         end
    //     end
    // end

endmodule