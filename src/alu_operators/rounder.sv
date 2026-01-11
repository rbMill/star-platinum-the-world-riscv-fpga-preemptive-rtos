`ifdef VERILATOR
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/b_shift.sv"
    `include "include/typedefs.sv"
`endif 

`timescale 1ns/100ps
/*******************************************************

    INPUT: Double
        unrounded = 52-bit Mantissa
    INPUT: Single
        unrounded = {23-bit Mantissa, 29'd0}

    Rounding Modes (rm):
    0. RNE : Round To Nearest, Ties to Even
    1. RTZ : Round Towards Zero (Truncate)
    2. RDN : Round Down (To -Infinity) 
    3. RUP : Round Up   (To +Infinity) 
    4. RMM : Round to Nearest, Ties to Max Magnitude

********************************************************/

/********************************************************

    ROUNDING CONDITIONS

    RNE:
    If      grs_i > 3'b100, unrounded + 1
    Else if grs_i < 3'b100, unrounded
    Else                  , unrounded + unrounded[0]

        // More Than Half Way
            01.11_110 -> 10.00 (Up / or plus 1)

        // Less Than Half Way
            01.11_010 -> 01.11 (Down / Truncate)

        // HalfWay
            01.11_100 -> 10.00 (Up)
            01.10_100 -> 01.10 (Down / Truncate)

    RDN:
    If Negative, unrounded + 1
    Else         unrounded

    RUP:
    If Positive, unrounded + 1
    Else         unrounded

    RMM:
    If      grs_i > 3'b100, unrounded + 1
    Else if grs_i < 3'b100, unrounded
    Else                  , 

        // More Than or Equal to Half Way
            01.11_110 -> 10.00 (Up / plus 1)

        // Less Than Half Way
            01.11_010 -> 01.11 (Down / Truncate)

********************************************************/
import typedefs::rm_t;
module rounder #(
    localparam MWIDTH       = 52,                    // Double Precision Mantissa Width                         
    localparam SM_WIDTH     = 23,                    // Single Precision Mantissa Width                 
    localparam EWIDTH       = 11,                    // Double Precision Exponent Width
    localparam GRSWIDTH     = 3                     // Guard, Round, Sticky Bit
) (
    input   logic                sign,              // 0 - Positive     1 - Negative
    input   logic                isDouble,          // 0 - Single       1 - Double
    input   rm_t                 rm,
    input   logic [GRSWIDTH-1:0] grs_i,
    input   logic [  MWIDTH-1:0] unrounded,
    input   logic [  EWIDTH-1:0] old_exp,
    output  logic [        63:0] fp_o,
    output  logic                of,
    output  logic                uf,
    output  logic                nx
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
    kogge #(MWIDTH+2) rounder ( .op_a({hbit, unrounded}),
                                .op_b({23'd0, s_rbit, 28'd0, d_rbit}),
                                .cin(0),
                                .sum(unnorm_rounded));

    // When unnorm_rounded[53](carry), new_exp = old_exp + 1;    
    kogge #(EWIDTH+1) exp_add ( .op_a(isDouble ? {1'b0, old_exp} : {4'd0, old_exp[7:0]}),
                                .op_b(12'd0),
                                .cin(unnorm_rounded[53]),
                                .sum(new_exp_buf));

    // When unnorm_rounded[53](carry), norm_rounded = unnorm_rounded >> 1;
    b_shift #(MWIDTH+2) bs    ( .in(unnorm_rounded),
                                .s(unnorm_rounded[53]),
                                .lr(1),
                                .m(0),
                                .out(norm_rounded)); 

    always_comb begin : HIDDEN_BIT
        hbit = |old_exp;
    end

    always_comb begin : SINGLE_DOUBLE_ROUNDBITS

        case (rm)
            RNE:  begin
                    if (grs_i > 3'b100) begin
                        s_rbit = !isDouble;
                        d_rbit = isDouble;
                    end
                    else if (grs_i < 3'b100) begin
                        s_rbit = 0;
                        d_rbit = 0;
                    end
                    else begin
                        s_rbit = !isDouble && unrounded[29];
                        d_rbit = isDouble && unrounded[0];                        
                    end
                end  

            RTZ:  begin
                    s_rbit = 0;
                    d_rbit = 0;
                end  

            RDN:  begin
                    if (sign && |grs_i) begin
                        s_rbit = !isDouble;
                        d_rbit = isDouble;
                    end
                    else begin
                        s_rbit = 0;
                        d_rbit = 0;
                    end
                end  
                
            RUP:  begin
                    if (!sign && |grs_i) begin
                        s_rbit = !isDouble;
                        d_rbit = isDouble;
                    end
                    else begin
                        s_rbit = 0;
                        d_rbit = 0;
                    end
                end  

            RMM:  begin
                    if (grs_i >= 3'b100) begin
                        s_rbit = !isDouble;
                        d_rbit = isDouble;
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

        isOF = (isDouble && (new_exp_buf[EWIDTH] || &new_exp_buf[10:0])) ||
                (!isDouble && (new_exp_buf[8] || &new_exp_buf[7:0]));

        if(isOF) begin
            case (rm)
                RNE, RMM: begin
                    rounded = 0;
                    new_exp = {EWIDTH{1'b1}};  
                end
                RTZ : begin
                    rounded = {MWIDTH{1'b1}};
                    new_exp = {{(EWIDTH-1){1'b1}}, 1'b0};
                end
                RDN : begin
                    rounded = !sign ? {MWIDTH{1'b1}} : 0;                           // Positive Overflow results in Most Positive Normal
                    new_exp = !sign ? {{(EWIDTH-1){1'b1}}, 1'b0} : {EWIDTH{1'b1}};  // Negative Overflow results in -Inf
                end
                RUP : begin
                    rounded =  sign ? {MWIDTH{1'b1}} : 0;                           // Negative Overflow results in Most Negative Normal
                    new_exp =  sign ? {{(EWIDTH-1){1'b1}}, 1'b0} : {EWIDTH{1'b1}};  // Positive Overflow results in +Inf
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
        fp_o = {sign, new_exp, rounded};
    end

    always_comb begin : STATUS_FLAGS

        // Overflow Condition: new_exp is all 1's
        of  = isOF;

        // Inexact Condition : Input generates Overflow or needs rounding
        nx  = isOF || |grs_i; 

        // Underflow Condition: Subnormal (exp is 0) and needs rounding
        uf  = (new_exp == 0) && |grs_i;

    end

endmodule