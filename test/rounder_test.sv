`timescale 1ns/100ps

`ifdef VERILATOR
    `include "src/alu_operators/rounder.sv"
    `include "include/typedefs.sv"
    `include "include/param.sv"
    `include "test/func_coverage/round_cov.sv"
`endif 
/*

    Do NOT define "MUL" during compilation as it will cause error

    FUNCTIONAL COVERAGE
    1.  No Rounding
    2.  Overflow x Rounding
    3a. RNE x No Rounding
    3b. RNE x Zero
    3c. RNE x GT_Half x Non-Overflow
    3d. RNE x GT_Half x Overflow
    3e. RNE x LT_Half
    3f. RNE x EQ_Half x Non-Overflow x RoundUp
    3g. RNE x EQ_Half x Overflow x RoundUp
    3h. RNE x EQ_Half x RoundDown
    4a. RTZ x No Rounding
    4b. RTZ x Zero
    4c. RTZ x Non-Overflow
    4d. RTZ x Overflow
    5a. RDN x No Rounding
    5b. RDM x Zero
    5c. RDN x RoundUp x Non-Overflow
    5d. RDN x RoundUp x Overflow
    5e. RDN x RoundDown
    6a. RUP x No Rounding
    6b. RUP x Zero
    6c. RUP x RoundUp x Non-Overflow
    6d. RUP x RoundUp x Overflow
    6e. RUP x RoundDown
    7a. RMM x No Rounding
    7b. RMM x Zero
    7c. RMM x GT_Half x Non-Overflow
    7d. RMM x GT_Half x Overflow
    7e. RMM x LT_Half
    7f. RMM x EQ_Half x Non-Overflow x RoundUp
    7g. RMM x EQ_Half x Overflow x RoundUp
    7h. RMM x EQ_Half x RoundDown

*/

import param::*;
import round_cov::*;
import typedefs::*;
module round_test;
    
    typedef logic [  MWIDTH-1:0] mantissa_t;
    typedef logic [  EWIDTH-1:0] exponent_t;
    typedef logic [ RMWIDTH-1:0] rm_t;
    typedef logic [GRSWIDTH-1:0] grs_t;

    logic       sign;              // 0 - Positive     1 - Negative
    logic       isDouble;          // 0 - Single       1 - Double
    rm_t        rm;
    grs_t       grs_i;
    mantissa_t  unrounded;
    exponent_t  old_exp;
    mantissa_t  rounded;
    exponent_t  new_exp;
    logic [63:0]fp_o;
    logic       overflow;
    logic       inexact;
    logic       underflow;
    mantissa_t  x_rounded;
    exponent_t  x_new_exp;
    logic [63:0]x_fp_o;
    logic       x_overflow;
    logic       x_inexact;
    logic       x_underflow;

    rounder round ( .*
                    // .sign       (single_class.sign),
                    // .isDouble   (single_class.isDouble),
                    // .rm         (single_class.rm),
                    // .grs_i      (single_class.grs_i),
                    // .unrounded  (single_class.unrounded),
                    // .old_exp    (single_class.old_exp),
                    // .fp_o       (fp_o)
                    );

    funccov_round single_class = new();
    funccov_round double_class = new();
    bit rup_flag;
    bit rdn_flag;

    `ifdef TIMEOUT
        initial begin
            #100ms 
            $display("TIMEOUT");
            single_class.print_cover(1, MIN_COVER);
            double_class.print_cover(0, MIN_COVER);
            $finish();
        end
    `endif

    initial begin
        do begin
            for (int i = 0; i < TESTNUM; i++) begin
                if (single_class == null) $display("Null");
                
                void'(single_class.randomize());
                    
                // To Cover those with Zero_Cond Coverpoint
                if (i inside {[0:20]}) begin
                    single_class.unrounded_single   = 0;
                    single_class.unrounded_double   = 0;
                    single_class.unrounded          = 0;
                    single_class.old_exp            = 0;
                end

                    sign        = single_class.sign;
                    isDouble    = single_class.isDouble;
                    rm          = single_class.rm;
                    grs_i       = single_class.grs_i;
                    unrounded   = single_class.unrounded;
                    old_exp     = single_class.old_exp;

                #1; GetExpected(.unrounded_double   (single_class.unrounded_double),
                                .unrounded_single   (single_class.unrounded_single),
                                .old_exp            (single_class.old_exp),
                                .grs_i              (single_class.grs_i),
                                .rm                 (single_class.rm),
                                .sign               (single_class.sign),
                                .isDouble           (single_class.isDouble));
                #1;
                    rounded = round.rounded;
                    new_exp = round.new_exp;
                #1;
                if (isDouble) begin
                    double_class.sample(.isOutput(0),
                                        .isSingle(0),
                                        .rup_flag(rup_flag),
                                        .rdn_flag(rdn_flag),
                                        .rounded(rounded),
                                        .new_exp(new_exp),
                                        .arr(double_class.cov_i),
                                        .overflow(overflow),
                                        .inexact(inexact),
                                        .underflow(underflow));
                    double_class.sample(.isOutput(1),
                                        .isSingle(0),
                                        .rup_flag(rup_flag),
                                        .rdn_flag(rdn_flag),
                                        .rounded(rounded),
                                        .new_exp(new_exp),
                                        .arr(double_class.cov_o),
                                        .overflow(overflow),
                                        .inexact(inexact),
                                        .underflow(underflow));
                end

                else begin
                    single_class.sample(.isOutput(0),
                                        .isSingle(1),
                                        .rup_flag(rup_flag),
                                        .rdn_flag(rdn_flag),
                                        .rounded(rounded),
                                        .new_exp(new_exp),
                                        .arr(single_class.cov_i),
                                        .overflow(overflow),
                                        .inexact(inexact),
                                        .underflow(underflow));
                    single_class.sample(.isOutput(1),
                                        .isSingle(1),
                                        .rup_flag(rup_flag),
                                        .rdn_flag(rdn_flag),
                                        .rounded(rounded),
                                        .new_exp(new_exp),
                                        .arr(single_class.cov_o),
                                        .overflow(overflow),
                                        .inexact(inexact),
                                        .underflow(underflow)); 
                end

                #1;
                assert ((fp_o == x_fp_o) && 
                        ({overflow, inexact, underflow} == {x_overflow, x_inexact, x_underflow}))  begin
                    `ifdef PASS
                        $display("PASSED -> Old Exp: %4d GRS: %3b Unrounded: %b", round.old_exp, round.grs_i, round.unrounded);
                        $display("          New Exp: %4d          Rounded:   %b", new_exp, rounded);
                    `endif
                end
                else   begin
                    $display("TEST FAILED");
                    $display("FAILED -> isDouble: %b RM: %d Old Exp: %4d GRS: %3b Unrounded: %b_%b", round.isDouble, round.rm, round.old_exp, round.grs_i, round.unrounded[51 -: 23], round.unrounded[0 +: 29]);
                    $display("          isDouble: %b RM: %d New Exp: %4d FLAG %3b Rounded:   %b_%b", single_class.isDouble, single_class.rm, new_exp, {overflow, inexact, underflow}, rounded[51 -: 23], rounded[0 +: 29]);
                    $display("Expected: isDouble: %b RM: %d New Exp: %4d FLAG %3b Rounded:   %b_%b", single_class.isDouble, single_class.rm, x_new_exp, {x_overflow, x_inexact, x_underflow}, x_rounded[51 -: 23], x_rounded[0 +: 29]);
                    $error("TEST FAILED");
                end
            end 
            `ifdef PARTIAL_COV
                $display("PARTIAL COVERAGE RESULT DONE");
                single_class.print_cover(1, MIN_COVER);
                double_class.print_cover(0, MIN_COVER);
            `endif
        end
        while ((single_class.zero_cov > 0) || (double_class.zero_cov > 0));

        $display("TEST PASSED");
        single_class.print_cover(1, MIN_COVER);
        double_class.print_cover(0, MIN_COVER);
        $finish();

    end

    task automatic GetExpected( bit [53:0]  unrounded_double,
                                bit [24:0]  unrounded_single,
                                exponent_t  old_exp,
                                grs_t       grs_i,
                                rm_t        rm,
                                bit         sign,
                                bit         isDouble);

        logic [53:0] unrounded_buf;

        // Hidden Bit
        unrounded_double[52] = old_exp != 0;
        unrounded_single[23] = old_exp != 0;

        if (grs_i == 0 && (rm inside {[RNE:RMM]})) begin
            x_rounded = unrounded;
            x_new_exp = old_exp;
            rup_flag = 0;
            rdn_flag = 0;
        end

        else  begin
            case (rm)
                RNE : begin
                    if (grs_i > 3'b100)begin
                        unrounded_buf = isDouble ? (unrounded_double + 1) : {unrounded_single + 1, 29'd0};
                        x_rounded = unrounded_buf >> unrounded_buf[53];
                        x_new_exp = old_exp + unrounded_buf[53];
                        rup_flag = 1;
                        rdn_flag = 0;
                    end
                    else if (grs_i < 3'b100) begin
                        x_rounded = isDouble ? unrounded_double : {unrounded_single, 29'd0};
                        x_new_exp = old_exp;
                        rup_flag = 0;
                        rdn_flag = 1;
                    end
                    else begin
                        if ((isDouble && unrounded_double[0]) || (!isDouble && unrounded_single[0])) begin
                            unrounded_buf = isDouble ? (unrounded_double + 1) : {(unrounded_single + 1), 29'd0};
                            rup_flag = 1;
                            rdn_flag = 0;
                        end
                        else begin
                            unrounded_buf = isDouble ? unrounded_double : {unrounded_single, 29'd0};
                            rup_flag = 0;
                            rdn_flag = 1;
                        end
                        x_rounded = unrounded_buf >> unrounded_buf[53];
                        x_new_exp = old_exp + unrounded_buf[53];
                    end
                end

                RTZ : begin
                    unrounded_buf = isDouble ? unrounded_double: {unrounded_single, 29'd0};
                    x_rounded = unrounded_buf;
                    x_new_exp = old_exp;
                    rup_flag = 0;
                    rdn_flag = 1;
                end

                RDN : begin
                    if (sign) begin
                        unrounded_buf = isDouble ? (unrounded_double + 1) : {unrounded_single + 1, 29'd0};
                        x_rounded = unrounded_buf >> unrounded_buf[53];
                        x_new_exp = old_exp + unrounded_buf[53];
                        rup_flag = 1;
                        rdn_flag = 0;
                    end
                    else begin
                        unrounded_buf = isDouble ? unrounded_double: {unrounded_single, 29'd0};
                        x_rounded = unrounded_buf;
                        x_new_exp = old_exp;                    
                        rup_flag = 0;
                        rdn_flag = 1;
                    end
                end

                RUP : begin
                    if (!sign) begin
                        unrounded_buf = isDouble ? (unrounded_double + 1) : {unrounded_single + 1, 29'd0};
                        x_rounded = unrounded_buf >> unrounded_buf[53];
                        x_new_exp = old_exp + unrounded_buf[53];
                        rup_flag = 1;
                        rdn_flag = 0;
                    end
                    else begin
                        unrounded_buf = isDouble ? unrounded_double: {unrounded_single, 29'd0};
                        x_rounded = unrounded_buf;
                        x_new_exp = old_exp;                    
                        rup_flag = 0;
                        rdn_flag = 1;
                    end
                end

                RMM : begin
                    if (grs_i >= 3'b100)begin
                        unrounded_buf = isDouble ? (unrounded_double + 1) : {unrounded_single + 1, 29'd0};
                        x_rounded = unrounded_buf >> unrounded_buf[53];
                        x_new_exp = old_exp + unrounded_buf[53];
                        rup_flag = 1;
                        rdn_flag = 0;
                    end
                    else begin
                        x_rounded = isDouble ? unrounded_double : {unrounded_single, 29'd0};
                        x_new_exp = old_exp;
                        rup_flag = 0;
                        rdn_flag = 1;
                    end
                end

                default: begin
                    x_rounded   = 0;
                    x_new_exp   = 0;
                    rup_flag    = 0;
                    rdn_flag    = 0;
                    x_overflow  = 0;
                    x_inexact   = 0;
                    x_underflow = 0;
                end
            endcase
        end

        if ( (isDouble && x_new_exp == 2047) || (!isDouble && x_new_exp >= 255) ) begin
            x_rounded = 0;
            x_new_exp = {EWIDTH{1'b1}};
        end

        if (rm inside {[0:4]}) begin
            x_overflow    = &x_new_exp;
            x_inexact     = |grs_i;
            x_underflow   = (x_new_exp == 0) && inexact;
        end

        x_fp_o = {single_class.sign, x_new_exp, x_rounded};

    endtask //automatic

endmodule