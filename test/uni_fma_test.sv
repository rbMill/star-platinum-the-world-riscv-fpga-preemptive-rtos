`timescale 1ns/100ps

import uni_fma_cov_pkg::*;
import uni_fma_score_pkg::*;
import param::*;
import typedefs::dataformat_t;
module uni_fma_test;

    // Classes
    uni_fma_cov cov = new();
    uni_fma_score score = new();

    // DUT Signals
    bit [63:0] dut_out64;
    bit [31:0] dut_out32;
    bit [3:0] dut_flags;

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
    bit                     in_valid_dut;
    bit                     in_valid_i;
    bit                     valid_o_dut;
    bit                     valid_o_64;
    bit                     valid_o_32;
    fpnew_pkg::status_t     ref_flags64;
    fpnew_pkg::status_t     ref_flags32;
    bit       [3:0]         ref_flags;

    // For Display
    string ctrl_str[] = '{
        "INT_ADD",
        "INT_SUB",
        "INT_MUL",
        "INT_MULH",
        "INT_MULHSU",
        "INT_MULHU",
        "INT_LT",
        "INT_LTU",
        "INT_GTEQ",
        "INT_GTEQU",
        "INT_EQ",
        "INT_NEQ",
        "FP_S_ADD",
        "FP_S_SUB",
        "FP_S_MUL",
        "FP_S_MUL-ADD",
        "FP_S_MUL-SUB",
        "FP_S_NEG-MUL-ADD",
        "FP_S_NEG-MUL-SUB",
        "FP_D_ADD",
        "FP_D_SUB",
        "FP_D_MUL",
        "FP_D_MUL-ADD",
        "FP_D_MUL-SUB",
        "FP_D_NEG-MUL-ADD",
        "FP_D_NEG-MUL-SUB"
    }; 
    string rm_str[5]    = '{"RNE", "RTZ", "RDN", "RUP", "RMM"}; 
    dataformat_t datatype;

    // Temporary Variables
    bit      [31:0]         singleA_bin;
    bit      [31:0]         singleB_bin;
    bit      [31:0]         singleC_bin;
    bit                     isCorrect;
    bit      [ 4:0]         dut_ctrl;

    // Module Instances
    uni_fma dut (   .clk(clk),
                    .rst_n(rst_n),
                    .valid_i(in_valid_i),
                    .opa_i(cov.op_a),
                    .opb_i(cov.op_b),
                    .opc_i(cov.op_c),
                    .ctrl_i(dut_ctrl),
                    .rm_i(cov.rm),
                    .out_o(dut_out64),
                    .valid_o(valid_o_dut),
                    .of_o(dut_flags[2]),
                    .uf_o(dut_flags[1]),
                    .nx_o(dut_flags[0]),
                    .nv_o(dut_flags[3])
                    );

    /*verilator tracing_off*/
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
        .out_valid_o(valid_o_64)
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
        .out_valid_o(valid_o_32)
    );
    /*verilator tracing_on*/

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

    `ifdef FST
        initial begin
            $dumpfile("uni_fma.fst");
            $dumpvars(0, dut);
        end
    `endif

    //INTEGER MULTIPLICATION TESTING
    longint signed signed_prod;
    int unsigned signed_a;
    longint unsigned unsigned_prod;
    int i, j, k;
    int file;

    event rand_done;
    event ctrl_decode;
    event valid_actout;
    event valid_int;
    event valid_expout;
    event assert_done;

    /********************************************************************************************************************************************
                                                                STIMULI
    ********************************************************************************************************************************************/
    `ifdef FMA
        localparam COUNT = 5;
        localparam ENDCOUNT = 6;
    `elsif NFMA
        localparam COUNT = 6;
        localparam ENDCOUNT = 7;
    `elsif ADDSUB
        localparam COUNT = 3;
        localparam ENDCOUNT = 4;
    `elsif MUL
        localparam COUNT = 4;
        localparam ENDCOUNT = 5;
    `elsif IMUL
        localparam COUNT = 2;
        localparam ENDCOUNT = 3;
    `elsif FP
        localparam COUNT = 3;
        localparam ENDCOUNT = 7;
    `elsif INT
        localparam COUNT = 0;
        localparam ENDCOUNT = 3;
    `elsif GENERAL
        localparam COUNT = 7;
        localparam ENDCOUNT = 11;
    `elsif ISOLATED
        localparam COUNT = 0;
        localparam ENDCOUNT = 7;
    `else
        localparam COUNT = 0;
        localparam ENDCOUNT = 11;
    `endif 

    initial begin

        @(posedge clk); 
        rst_n = 1; 
        @(posedge clk);

        for (i = COUNT; i < ENDCOUNT; i++) begin   : FOR_LOOP

            cov.constraint_mode(0);
            case (i)
                0 : cov.int_comp.constraint_mode(1);
                1 : cov.int_addsub.constraint_mode(1);
                2 : cov.int_mul.constraint_mode(1);
                3 : cov.fp_addsub.constraint_mode(1);
                4 : cov.fp_mul.constraint_mode(1);
                5 : cov.fp_maddsub.constraint_mode(1);
                6 : cov.fp_nmaddsub.constraint_mode(1);
                7 : cov.int_all.constraint_mode(1);
                8 : cov.s_all.constraint_mode(1);
                9 : cov.d_all.constraint_mode(1);
                10: cov.all.constraint_mode(1);       
            endcase
            
            if (i inside {[3 : 6]}) j = 0;
            else                    j = 1;

            for (k = j; k < 2; k++) begin : FOR_LOOP2
                
                if (i == 10) begin
                    cov.constraint_isDoubleOnly = 2;
                end
                else begin
                    cov.constraint_isDoubleOnly = k;
                end

                repeat (TESTNUM) begin           : REPEAT_LOOP
                    in_valid_i = 0;
                    @(posedge clk);
                    
                    `ifdef SAMPLE
                        cov.ctrl = 15;
                        cov.rm   = 3'b010;
                        cov.op_a = 64'h00032d32a0000000;
                        cov.op_b = 64'h8000000080000000;
                        cov.op_c = 64'h800fffffe0000000;
                    `else
                        void'(cov.randomize()); 
                    `endif

                    -> rand_done;
                    `ifdef EVENT_DISP $display("RandDone"); `endif

                    @(ctrl_decode);

                    if ( cov.ctrl inside {14, 21} ) begin
                        // Double Operands
                        if (cov.rm == 3'b010) begin
                            bin64_ops_i = '{$realtobits(+0.0), cov.op_b, cov.op_a };    
                        end
                        else begin
                            bin64_ops_i = '{$realtobits(-0.0), cov.op_b, cov.op_a };    
                        end
                        // Single Operands
                        singleA_bin = {cov.op_a[63], cov.op_a[52 +: 8], cov.op_a[51 -: 23]};
                        singleB_bin = {cov.op_b[63], cov.op_b[52 +: 8], cov.op_b[51 -: 23]};
                        bin32_ops_i = '{32'h00000000,singleB_bin, singleA_bin};
                    end
                    else if ( cov.ctrl inside {12, 13, 19, 20} ) begin
                        // Double Operands
                        bin64_ops_i = '{cov.op_b, cov.op_a, $realtobits(1.0)};

                        // Single Operands
                        singleA_bin = {cov.op_a[63], cov.op_a[52 +: 8], cov.op_a[51 -: 23]};
                        singleB_bin = {cov.op_b[63], cov.op_b[52 +: 8], cov.op_b[51 -: 23]};
                        bin32_ops_i = '{singleB_bin, singleA_bin, 32'h3F800000};
                    end
                    else begin
                        // Double Operands
                        bin64_ops_i = '{cov.op_c, cov.op_b, cov.op_a};

                        // Single Operands
                        singleA_bin = {cov.op_a[63], cov.op_a[52 +: 8], cov.op_a[51 -: 23]};
                        singleB_bin = {cov.op_b[63], cov.op_b[52 +: 8], cov.op_b[51 -: 23]};
                        singleC_bin = {cov.op_c[63], cov.op_c[52 +: 8], cov.op_c[51 -: 23]};
                        bin32_ops_i = '{singleC_bin, singleB_bin, singleA_bin};
                    end

                    // Some Reference Model Input Signal
                    rnd_mode_i = fpnew_pkg::roundmode_e'(cov.rm);
                    case (cov.ctrl)
                        12, 13, 19, 20: op_i = fpnew_pkg::ADD;
                        14, 21        : op_i = fpnew_pkg::MUL;
                        15, 16, 22, 23: op_i = fpnew_pkg::FMADD;
                        17, 18, 24, 25: op_i = fpnew_pkg::FNMSUB;
                        default: op_i = fpnew_pkg::ADD;
                    endcase

                    case (cov.ctrl)
                        12, 15, 18, 19, 22, 25:  op_mod_i = 0;
                        default: op_mod_i = 1;
                    endcase

                    in_valid_i = 1;

                    // wait_FPevent();

                    // // Delay to allow the reference model to process the inputs
                    case (cov.ctrl) inside
                        [ 0:11] : wait(valid_int.triggered);                // For 1-Cycle Operations
                        [12:18] : wait( valid_o_32 && valid_o_dut );
                        [19:25] : wait( valid_o_64 && valid_o_dut );
                    endcase
                    -> valid_actout;
                    `ifdef EVENT_DISP $display("ValidActOut"); `endif

                    @(assert_done);

                end                         : REPEAT_LOOP

            end     : FOR_LOOP2

            case (i)
                0 : $display("INTEGER COMPARISON DONE");
                1 : $display("INTEGER ADDITION/SUBTRACTION DONE");
                2 : $display("INTEGER MULTIPLICATION DONE");
                3 : $display("FP ADDITION/SUBTRACTION DONE");
                4 : $display("FP MULTIPLICATION DONE");
                5 : $display("FP FUSED MULTIPLICATION-ADDITION/SUBTRACTION DONE");
                6 : $display("FP FUSED NEGATED MULTIPLICATION-ADDITION/SUBTRACTION DONE");
                7 : $display("RANDOM INTEGER OPERATIONS DONE");
                8 : $display("RANDOM SINGLE-PRECISION FP OPERATIONS DONE");
                9 : $display("RANDOM DOUBLE-PRECISION FP OPERATIONS DONE");
                10: $display("RANDOM OPERATIONS DONE\n");
            endcase

        end                             : FOR_LOOP

        `ifndef MUL_SIM
            $fclose(file);
        `endif
        @(posedge clk);
        @(posedge clk);
        score.print_summary();
        cov.print_cover(MIN_COVER, 0);
        $finish();
    end

    initial begin
        forever begin
            @(valid_o_dut);
            -> valid_int;
        end
    end

    initial begin
        forever begin
            @(valid_expout);

            // Tallies the error output
            score.check(cov.ctrl, isCorrect);

            // Samples the inputs for functional coverage
            cov.sample(dut_out64, dut_flags);
        end
    end

    /********************************************************************************************************************************************
                                                                EXPECTED VALUE
    ********************************************************************************************************************************************/
    initial begin
        forever begin
            @(valid_actout);
            // GET EXPECTED OUTPUT
            case (cov.ctrl) inside
                0 : ref_result      = cov.intA + cov.intB;
                1 : ref_result      = cov.intA - cov.intB;
                2 : ref_result      = $signed(cov.intA) * $signed(cov.intB);
                3 : begin
                    signed_prod     = $signed(cov.intA) * $signed(cov.intB);
                    ref_result      = signed_prod[63:32];
                end
                4 : begin
                    signed_a        = cov.intA[31] ? -$signed(cov.intA[31:0]) : (cov.intA[31:0]);
                    unsigned_prod   = signed_a * cov.intB;
                    signed_prod     = cov.intA[31] ? ~unsigned_prod + 1 : unsigned_prod;
                    ref_result      = signed_prod[63:32];
                end
                5 : begin
                    unsigned_prod   = cov.intA[31:0] * cov.intB[31:0];
                    ref_result      = unsigned_prod[63:32];
                end
                6 : ref_result      = $signed(cov.intA) < $signed(cov.intB);
                7 : ref_result      = $unsigned(cov.intA) < $unsigned(cov.intB);
                8 : ref_result      = $signed(cov.intA) >= $signed(cov.intB);
                9 : ref_result      = $unsigned(cov.intA) >= $unsigned(cov.intB);
                10: ref_result      = $signed(cov.intA) == $signed(cov.intB);
                11: ref_result      = $signed(cov.intA) != $signed(cov.intB);
                [12:18] : begin
                    ref_result      = {ref_result32[31], 3'd0, ref_result32[30 -: 8], ref_result32[22:0], 29'd0};
                    ref_flags       = {ref_flags32.NV, ref_flags32.OF, ref_flags32.UF, ref_flags32.NX};
                    dut_out32       = {dut_out64[63], dut_out64[59 -: 8], dut_out64[51 -: 23]};
                end
                [19:25] : begin
                    ref_result      = ref_result64;
                    ref_flags       = {ref_flags64.NV, ref_flags64.OF, ref_flags64.UF, ref_flags64.NX};
                end
            endcase

            // PRE-ASSERTION DATA FORMATTING
            case (cov.ctrl) inside
                [ 0:11] : begin
                    datatype        = INT_WITH_UNDERSCORE;
                end
                [12:18] : begin
                    datatype        = SINGLE_WITH_UNDERSCORE;
                end
                [19:25] : begin
                    datatype        = DOUBLE_WITH_UNDERSCORE;
                end
            endcase

            // Checks if the DUT output == Reference Model Output
            case (cov.ctrl) inside
                [ 0:11]: isCorrect = ref_result[31:0] == dut_out64[31:0];
                [12:18]: isCorrect = (dut_out32 == ref_result32) && (dut_flags == ref_flags);
                [19:25]: isCorrect = (dut_out64 == ref_result64) && (dut_flags == ref_flags);
            endcase
            -> valid_expout;
            `ifdef EVENT_DISP $display("ValidExpOut"); `endif
        end
    end


    /********************************************************************************************************************************************
                                                                    ASSERTION
    ********************************************************************************************************************************************/
    bit assert_signal;
    bit isDouble;
    initial begin

        file = $fopen("test/tb_results/uni_fma.txt");
        $timeformat(-9, 2, " ns", 15);

        forever begin
            @(valid_expout);
            assert_signal = 1;

            isDouble = cov_ctrl inside {[19:25]};

            assert( isCorrect ) begin
            end
            else begin
                score.print_error(datatype, cov.ctrl, cov.rm, cov.op_a, cov.op_b, dut_out64, ref_result, dut_flags, ref_flags);

                `ifdef MUL_SIM
                    $display("\nTEST FAILED @ %t", $time);
                    $display("Ref Flags32 %b", ref_flags32);
                    $display("Ref Flags64 %b", ref_flags64);
                    $display("  Out Ref_Model == Out DUT : %s", (dut_out64 == ref_result) ? "YES" : "NO");
                    $display("Flag Ref_Model == Flag DUT : %s", (dut_flags == ref_flags) ? "YES" : "NO");
                    $display("\nCTRL: %-s %b RM: %3s OpA: %g OpB: %g", 
                    ctrl_str[cov.ctrl], dut.ctrl_i, rm_str[cov.rm], score.ToReal(isDouble, cov.op_a), score.ToReal(isDouble, cov.op_b));
                    $display("                OpA: %s  %g", score.ToReadableBinary(cov.op_a, datatype), score.ToReal(isDouble, cov.op_a));
                    $display("            DUT_OpA: %s  %g", score.ToReadableBinary(dut.opa_i, datatype), score.ToReal(isDouble, dut.opa_i));
                    $display("                OpB: %s  %g", score.ToReadableBinary(cov.op_b, datatype), score.ToReal(isDouble, cov.op_b));
                    $display("            DUT_OpB: %s  %g", score.ToReadableBinary(dut.opb_i, datatype), score.ToReal(isDouble, dut.opb_i));
                    $display("                OpC: %s  %g", score.ToReadableBinary(cov.op_c, datatype), score.ToReal(isDouble, cov.op_c));
                    $display("            DUT_OpC: %s  %g", score.ToReadableBinary(dut.opc_i, datatype), score.ToReal(isDouble, dut.opc_i));
                    $display("           MulMantA: %b"    , dut.mul.opa_i);
                    $display("           MulMantB: %b"    , dut.mul.opb_i);
                    $display("           MulMantO: %b"    , dut.mul.prod_o);
                    $display("        AlignExpA_i: %d"    , dut.aligner.expa_i);
                    $display("        AlignExpB_i: %d"    , dut.aligner.expb_i);
                    $display("       AlignMantA_i: %b"    , dut.aligner.manta_i);
                    $display("       AlignMantB_i: %b"    , dut.aligner.mantb_i);
                    $display("   AlignPrepMantA_i: %b"    , dut.aligner.prep_manta);
                    $display("   AlignPrepMantB_i: %b"    , dut.aligner.prep_mantb);
                    $display("         Align_ALTB: %b"    , dut.aligner.altb);
                    $display("    Align_FinalALTB: %b"    , dut.aligner.final_altb);
                    $display("      Align_ExpDiff: %d %b" , dut.aligner.exp_diff, dut.aligner.exp_diff);
                    $display("      Align_AddSubO: %d %b" , dut.aligner.addsub_o, dut.aligner.addsub_o);
                    $display("       AlignMantA_o: %b"    , dut.aligner.manta_o);
                    $display("       AlignMantB_o: %b"    , dut.aligner.mantb_o);
                    $display("         AlignExp_o: %d"    , dut.aligner.exp_o);
                    $display("        AddSubMantA: %b"    , dut.format_addsub.manta_i);
                    $display("        AddSubMantB: %b"    , dut.format_addsub.mantb_i);
                    $display("        AddSubCompA: %b"    , dut.format_addsub.comp_opa);
                    $display("        AddSubCompB: %b"    , dut.format_addsub.comp_opb);
                    $display("        AddSubMantO: %b"    , dut.format_addsub.mant_o);
                    $display("         NormMant_i: %b"    , dut.mant_P4);
                    $display("          NormExp_i: %d"    , dut.expab_P4);
                    $display("  SubnormFromNegExp: %b" , dut.normalizer.isSubnormFromNegExp_i);
                    $display("          NormShift: %b %d" , dut.normalizer.lr, dut.normalizer.shift_count);
                    $display("         NormMant_o: %b"    , dut.mant_P5);
                    $display("          NormExp_o: %d"    , dut.expab_P5);
                    $display("          NormGRS_o: %b"    , dut.grs_P5);
                    $display("            DUT Out: %s  %g", score.ToReadableBinary(dut_out64, datatype), score.ToReal(isDouble, dut_out64));
                    $display("       RefModel_Out: %s  %g", score.ToReadableBinary(ref_result, datatype), score.ToReal(isDouble, ref_result));
                    $display("          DUT Flags: %b", dut_flags);
                    $display("     RefModel Flags: %b", ref_flags);
                                        
                    $display("         Error Diff: %g", score.ToReal(isDouble, ref_result) - score.ToReal(isDouble, dut_out64));
                    $display("  Binary Error Diff: %d", ref_result - dut_out64);

                `else
                    $fdisplay(file, "\nTEST FAILED @ %t", $time);
                    $fdisplay(file, "Ref Flags32 %b", ref_flags32);
                    $fdisplay(file, "Ref Flags64 %b", ref_flags64);
                    $fdisplay(file, "  Out Ref_Model == Out DUT : %s", (dut_out64 == ref_result) ? "YES" : "NO");
                    $fdisplay(file, "Flag Ref_Model == Flag DUT : %s", (dut_flags == ref_flags) ? "YES" : "NO");

                    $fdisplay(file, "\nCTRL: %-s %b RM: %3s OpA: %g OpB: %g", 
                    ctrl_str[cov.ctrl], dut.ctrl_i, rm_str[cov.rm], score.ToReal(isDouble, cov.op_a), score.ToReal(isDouble, cov.op_b));
                    $fdisplay(file, "                OpA: %s  %g", score.ToReadableBinary(cov.op_a, datatype), score.ToReal(isDouble, cov.op_a));
                    $fdisplay(file, "            DUT_OpA: %s  %g", score.ToReadableBinary(dut.opa_i, datatype), score.ToReal(isDouble, dut.opa_i));
                    $fdisplay(file, "                OpB: %s  %g", score.ToReadableBinary(cov.op_b, datatype), score.ToReal(isDouble, cov.op_b));
                    $fdisplay(file, "            DUT_OpB: %s  %g", score.ToReadableBinary(dut.opb_i, datatype), score.ToReal(isDouble, dut.opb_i));
                    $fdisplay(file, "                OpC: %s  %g", score.ToReadableBinary(cov.op_c, datatype), score.ToReal(isDouble, cov.op_c));
                    $fdisplay(file, "            DUT_OpC: %s  %g", score.ToReadableBinary(dut.opc_i, datatype), score.ToReal(isDouble, dut.opc_i));
                    $fdisplay(file, "      Special Cases: %b"    , dut.op_checker_isSpecial);
                    $fdisplay(file, "             FPCatA: %b"    , dut.op_checker.fpa_cat);
                    $fdisplay(file, "             FPCatB: %b"    , dut.op_checker.fpb_cat);
                    $fdisplay(file, "             FPCatC: %b"    , dut.op_checker.fpc_cat);
                    $fdisplay(file, "  Special Cases Cat: %d"    , dut.op_checker.category);
                    $fdisplay(file, "           MulMantA: %b"    , dut.mul.opa_i);
                    $fdisplay(file, "           MulMantB: %b"    , dut.mul.opb_i);
                    $fdisplay(file, "           MulMantO: %b"    , dut.mul.prod_o);
                    $fdisplay(file, "        AlignExpA_i: %d"    , $signed(dut.aligner.expa_i));
                    $fdisplay(file, "        AlignExpB_i: %d"    , dut.aligner.expb_i);
                    $fdisplay(file, "       AlignMantA_i: %b"    , dut.aligner.manta_i);
                    $fdisplay(file, "       AlignMantB_i: %b"    , dut.aligner.mantb_i);
                    $fdisplay(file, "   AlignPrepMantA_i: %b"    , dut.aligner.prep_manta);
                    $fdisplay(file, "   AlignPrepMantB_i: %b"    , dut.aligner.prep_mantb);
                    $fdisplay(file, "         Align_ALTB: %b"    , dut.aligner.altb);
                    $fdisplay(file, "    Align_FinalALTB: %b"    , dut.aligner.final_altb);
                    $fdisplay(file, "      Align_ExpDiff: %d %b" , $signed(dut.aligner.exp_diff), dut.aligner.exp_diff);
                    $fdisplay(file, "      Align_AddSubO: %d %b" , $signed(dut.aligner.addsub_o), dut.aligner.addsub_o);
                    $fdisplay(file, "       AlignMantA_o: %b"    , dut.aligner.manta_o);
                    $fdisplay(file, "       AlignMantB_o: %b"    , dut.aligner.mantb_o);
                    $fdisplay(file, "         AlignExp_o: %d"    , dut.aligner.exp_o);
                    $fdisplay(file, "        AddSubMantA: %b"    , dut.format_addsub.manta_i);
                    $fdisplay(file, "        AddSubMantB: %b"    , dut.format_addsub.mantb_i);
                    $fdisplay(file, "        AddSubCompA: %b"    , dut.format_addsub.comp_opa);
                    $fdisplay(file, "        AddSubCompB: %b"    , dut.format_addsub.comp_opb);
                    $fdisplay(file, "        AddSubMantO: %b"    , dut.format_addsub.mant_o);
                    $fdisplay(file, "         NormMant_i: %b"    , dut.mant_P4);
                    $fdisplay(file, "          NormExp_i: %d"    , dut.expab_P4);
                    $fdisplay(file, "         NormMant_o: %b"    , dut.mant_P5);
                    $fdisplay(file, "          NormExp_o: %d"    , dut.expab_P5);
                    $fdisplay(file, "          NormGRS_o: %b"    , dut.grs_P5);
                    $fdisplay(file, "            DUT Out: %s  %g", score.ToReadableBinary(dut_out64, datatype), score.ToReal(isDouble, dut_out64));
                    $fdisplay(file, "       RefModel_Out: %s  %g", score.ToReadableBinary(ref_result, datatype), score.ToReal(isDouble, ref_result));
                    $fdisplay(file, "          DUT Flags: %b", dut_flags);
                    $fdisplay(file, "     RefModel Flags: %b", ref_flags);
                                                                
                    $fdisplay(file, "         Error Diff: %g", score.ToReal(isDouble, ref_result) - score.ToReal(isDouble, dut_out64));
                    $fdisplay(file, "  Binary Error Diff: %d", ref_result - dut_out64);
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
    logic [3:0] cov_ctrl;
    initial begin
        forever begin
            @(rand_done);
            cov_ctrl = cov.ctrl;
            case (cov.ctrl)
                0 : dut_ctrl = 5'b00_000;
                1 : dut_ctrl = 5'b00_001;
                2 : dut_ctrl = 5'b01_000;
                3 : dut_ctrl = 5'b01_001;
                4 : dut_ctrl = 5'b01_010;
                5 : dut_ctrl = 5'b01_011;
                6 : dut_ctrl = 5'b11_000;
                7 : dut_ctrl = 5'b11_001;
                8 : dut_ctrl = 5'b11_010;
                9 : dut_ctrl = 5'b11_011;
                10: dut_ctrl = 5'b11_100;
                11: dut_ctrl = 5'b11_101;
                12: dut_ctrl = 5'b00_100;
                13: dut_ctrl = 5'b00_101;
                14: dut_ctrl = 5'b01_100;
                15: dut_ctrl = 5'b10_000;
                16: dut_ctrl = 5'b10_001;
                17: dut_ctrl = 5'b10_010;
                18: dut_ctrl = 5'b10_011;
                19: dut_ctrl = 5'b00_110;
                20: dut_ctrl = 5'b00_111;
                21: dut_ctrl = 5'b01_110;
                22: dut_ctrl = 5'b10_100;
                23: dut_ctrl = 5'b10_101;
                24: dut_ctrl = 5'b10_110;
                25: dut_ctrl = 5'b10_111;
                default: dut_ctrl = 5'b00_000;
            endcase
            -> ctrl_decode;
            `ifdef EVENT_DISP $display("CtrlDecode"); `endif
        end
    end

endmodule
