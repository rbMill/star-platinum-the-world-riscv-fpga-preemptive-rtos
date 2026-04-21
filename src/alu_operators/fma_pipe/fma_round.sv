`timescale 1ns/100ps
/*******************************************************

    INPUT: Double
        unrounded_i = 52-bit Mantissa
    INPUT: Single
        unrounded_i = {23-bit Mantissa, 29'd0}

    Rounding Modes (rm_i):
    0. RNE : Round To Nearest, Ties to Even
    1. RTZ : Round Towards Zero (Truncate)
    2. RDN : Round Down (To -Infinity) 
    3. RUP : Round Up   (To +Infinity) 
    4. RMM : Round to Nearest, Ties to Max Magnitude

********************************************************/

/********************************************************

    ROUNDING CONDITIONS

    RNE:
    If      grs_i > 3'b100, unrounded_i + 1
    Else if grs_i < 3'b100, unrounded_i
    Else                  , unrounded_i + unrounded_i[0]

        More Than Half Way
            01.11_110 -> 10.00 (Up / or plus 1)

        Less Than Half Way
            01.11_010 -> 01.11 (Down / Truncate)

        HalfWay
            01.11_100 -> 10.00 (Up)
            01.10_100 -> 01.10 (Down / Truncate)

    RDN:
    If Negative, unrounded_i + 1
    Else         unrounded_i

    RUP:
    If Positive, unrounded_i + 1
    Else         unrounded_i

    RMM:
    If      grs_i > 3'b100, unrounded_i + 1
    Else if grs_i < 3'b100, unrounded_i
    Else                  , 

        More Than or Equal to Half Way
            01.11_110 -> 10.00 (Up / plus 1)

        Less Than Half Way
            01.11_010 -> 01.11 (Down / Truncate)

********************************************************/
import typedefs::*;
module fma_round #(
    parameter MWIDTH       = 52,                    // Double Precision Mantissa Width                         
    parameter SM_WIDTH     = 23,                    // Single Precision Mantissa Width                 
    parameter EWIDTH       = 11,                    // Double Precision Exponent Width
    parameter GRSWIDTH     = 3                     // Guard, Round, Sticky Bit
) (
    input   logic                sign_i,              // 0 - Positive     1 - Negative
    input   logic                isDouble_i,          // 0 - Single       1 - Double
    input   rm_t                 rm_i,
    input   logic [GRSWIDTH-1:0] grs_i,
    input   logic [  MWIDTH  :0] unrounded_i,
    input   logic [  EWIDTH-1:0] old_exp_i,
    output  logic [        63:0] fp_o,
    output  logic                of_o,
    output  logic                uf_o,
    output  logic                nx_o
);
    
    logic                   hbit;               // Hidden Bit
    logic                   s_rbit;             // Bit to Add to Round
    logic                   d_rbit;             // Bit to Add to Round
    logic [  MWIDTH+1:0]    unnorm_rounded;     // Unnormalized Rounded Result (Carry, Hidden Bit, Mantissa)
    logic [  MWIDTH+1:0]    norm_rounded;       // Normalized   Rounded Result (Carry, Hidden Bit, Mantissa)
    logic [  EWIDTH  :0]    new_exp_buf;        
    logic [  MWIDTH-1:0]    rounded;
    logic [  EWIDTH-1:0]    new_exp;

    // Adds 1 to round up, if needed
    kogge #(MWIDTH+2) rounder ( .opa_i(unrounded_i),
                                .opb_i({23'd0, s_rbit, 28'd0, d_rbit}),
                                .cin_i(0),
                                .sum_o(unnorm_rounded));

    // When unnorm_rounded[53](carry), new_exp = old_exp_i + 1;    
    kogge #(EWIDTH+1) exp_add ( .opa_i(isDouble_i ? {1'b0, old_exp_i} : {4'd0, old_exp_i[7:0]}),
                                .opb_i(12'd0),
                                .cin_i(unnorm_rounded[53] || ( unnorm_rounded[52] && old_exp_i == 0 )),
                                .sum_o(new_exp_buf));

    // When unnorm_rounded[53](carry), norm_rounded = unnorm_rounded >> 1;
    always_comb begin : NORMALIZE_ROUNDED_RESULT
        norm_rounded = unnorm_rounded >> unnorm_rounded[53];
    end
    // b_shift #(MWIDTH+2) bs    ( .in(unnorm_rounded),
    //                             .s(unnorm_rounded[53]),
    //                             .lr(1),
    //                             .m(0),
    //                             .out(norm_rounded)); 

    // always_comb begin : HIDDEN_BIT
    //     hbit = |old_exp_i;
    // end

    always_comb begin : SINGLE_DOUBLE_ROUNDBITS

        case (rm_i)
            RNE:  begin
                    if (grs_i > 3'b100) begin
                        s_rbit = !isDouble_i;
                        d_rbit = isDouble_i;
                    end
                    else if (grs_i < 3'b100) begin
                        s_rbit = 0;
                        d_rbit = 0;
                    end
                    else begin
                        s_rbit = !isDouble_i && unrounded_i[29];
                        d_rbit = isDouble_i && unrounded_i[0];                        
                    end
                end  

            RTZ:  begin
                    s_rbit = 0;
                    d_rbit = 0;
                end  

            RDN:  begin
                    if (sign_i && |grs_i) begin
                        s_rbit = !isDouble_i;
                        d_rbit = isDouble_i;
                    end
                    else begin
                        s_rbit = 0;
                        d_rbit = 0;
                    end
                end  
                
            RUP:  begin
                    if (!sign_i && |grs_i) begin
                        s_rbit = !isDouble_i;
                        d_rbit = isDouble_i;
                    end
                    else begin
                        s_rbit = 0;
                        d_rbit = 0;
                    end
                end  

            RMM:  begin
                    if (grs_i >= 3'b100) begin
                        s_rbit = !isDouble_i;
                        d_rbit = isDouble_i;
                    end
                    else begin
                        s_rbit = 0;
                        d_rbit = 0;
                    end
                end  

            default: begin
                s_rbit = 0;
                d_rbit = 0;
            end
        endcase
    end

    logic isOF;
    always_comb begin : ROUNDED_AND_NEW_EXP

        isOF = (isDouble_i && (new_exp_buf[EWIDTH] || &new_exp_buf[10:0])) ||
                (!isDouble_i && (new_exp_buf[8] || &new_exp_buf[7:0]));

        if(isOF) begin
            case (rm_i)
                RNE, RMM: begin
                    rounded = 0;
                    new_exp = {EWIDTH{1'b1}};  
                end
                RTZ : begin
                    rounded = {MWIDTH{1'b1}};
                    new_exp = {{(EWIDTH-1){1'b1}}, 1'b0};
                end
                RDN : begin
                    rounded = !sign_i ? {MWIDTH{1'b1}} : 0;                           // Positive Overflow results in Most Positive Normal
                    new_exp = !sign_i ? {{(EWIDTH-1){1'b1}}, 1'b0} : {EWIDTH{1'b1}};  // Negative Overflow results in -Inf
                end
                RUP : begin
                    rounded =  sign_i ? {MWIDTH{1'b1}} : 0;                           // Negative Overflow results in Most Negative Normal
                    new_exp =  sign_i ? {{(EWIDTH-1){1'b1}}, 1'b0} : {EWIDTH{1'b1}};  // Positive Overflow results in +Inf
                end
                default: begin
                    rounded = 0;
                    new_exp = 0;
                end
            endcase
        end

        else begin
            rounded = norm_rounded;
            new_exp = new_exp_buf; 
        end

    end             : ROUNDED_AND_NEW_EXP

    always_comb begin : FLOATING_POINT_OUTPUT
        if (isDouble_i) begin
            fp_o = {sign_i, new_exp, rounded};
        end
        else begin
            fp_o = {sign_i, new_exp, rounded[51 -: 23], 29'd0};
        end
    end

    always_comb begin : STATUS_FLAGS

        // Overflow Condition: new_exp is all 1's
        of_o  = isOF;

        // Inexact Condition : Input generates Overflow or needs rounding
        nx_o  = isOF || |grs_i; 

        // Underflow Condition: Subnormal (exp is 0) and needs rounding
        // uf_o  = (new_exp == 0 | ( new_exp == 1 && old_exp_i == 0 && ( (~&grs_i[1:0]) & (rm_i != RTZ ) ) ) ) && |grs_i;
        // uf_o  = (new_exp == 0 | ( new_exp == 1 && old_exp_i == 0 && ( ( (~&grs_i[1:0]) & (rm_i inside {RNE, RMM}) ) ) )) && |grs_i; 
        // uf_o  = (new_exp == 0 | ( new_exp == 1 && old_exp_i == 0 && ( ( (~&grs_i[1:0]) & (rm_i inside {RNE, RMM}) ) | ( (~&grs_i) & (rm_i inside {RUP, RDN}) ) ) )) && |grs_i;
        uf_o  = (new_exp == 0 | ( new_exp == 1 && old_exp_i == 0 && ( ( (~&grs_i[1:0]) & (rm_i inside {RNE, RMM}) ) | ( ( grs_i inside {1, 3, 4, 5} ) & (rm_i inside {RUP, RDN}) ) ) )) && |grs_i;

    end

endmodule