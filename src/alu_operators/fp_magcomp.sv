`ifdef VERILATOR
    `include "src/alu_operators/magcomp.sv"
`endif 
/*

    INPUT: Double
        isDouble    = 1
        op_a        = doubleA
        op_b        = doubleB
        
    INPUT: Single
        isDouble    = 0
        op_a        = {32'd0, singleA}
        op_b        = {32'd0, singleB}

*/

module fp_magcomp #(
    localparam MWIDTH = 52,
    localparam EWIDTH = 11
) (
    input   logic [63:0] op_a,
    input   logic [63:0] op_b,
    input   logic        isDouble,
    output  logic        gt,
    output  logic        lt,
    output  logic        eq
);

    logic [MWIDTH-1:0]  mant_a;
    logic [MWIDTH-1:0]  mant_b;
    logic [EWIDTH-1:0]  exp_a;
    logic [EWIDTH-1:0]  exp_b;
    logic               sign_a;
    logic               sign_b;
    
    logic sign_gt, sign_lt, sign_eq;
    logic exp_gt, exp_lt, exp_eq;
    logic mant_gt, mant_lt, mant_eq;
    logic both_neg;

    always_comb begin   : PREPROCESSING
        mant_a  = isDouble ? op_a[51: 0]    : op_a[22: 0];
        mant_b  = isDouble ? op_b[51: 0]    : op_b[22: 0];
        exp_a   = isDouble ? op_a[62:52]    : op_a[30:23];
        exp_b   = isDouble ? op_b[62:52]    : op_b[30:23];
        sign_a  = isDouble ? op_a[63   ]    : op_a[31];
        sign_b  = isDouble ? op_b[63   ]    : op_b[31];
    end                 : PREPROCESSING
    
    always_comb begin   : SIGN_COMPARISON
        if (sign_a > sign_b) begin
            sign_gt = 1;
            sign_lt = 0;
            sign_eq = 0;
        end        
        else if (sign_a < sign_b) begin
            sign_gt = 0;
            sign_lt = 1;
            sign_eq = 0;
        end
        else begin
            sign_gt = 0;
            sign_lt = 0;
            sign_eq = 1;
        end
    end                 : SIGN_COMPARISON
    
    // Compares Exponents
    magcomp #(EWIDTH) exponent_comp (   .op_a(exp_a),
                                        .op_b(exp_b),
                                        .gt(exp_gt),
                                        .lt(exp_lt),
                                        .eq(exp_eq) );

    // Compares Mantissa
    magcomp #(MWIDTH) mantissa_comp (   .op_a(mant_a),
                                        .op_b(mant_b),
                                        .gt(mant_gt),
                                        .lt(mant_lt),
                                        .eq(mant_eq) );


    always_comb begin   : CHECKS_IF_BOTH_ARE_NEGATIVE
        both_neg        = sign_a && sign_b;
    end                 : CHECKS_IF_BOTH_ARE_NEGATIVE

    always_comb begin   : EQ_OUTPUT
        logic zero      = (~|mant_a) && (~|mant_b) && (~|exp_a) && (~|exp_b);   // Considers -0 = +0
        logic equal     = mant_eq && exp_eq && sign_eq;
        eq              = zero || equal;
    end                 : EQ_OUTPUT

    always_comb begin   : GT_OUTPUT
        logic gt_and1   = exp_gt && sign_eq;
        logic gt_and2   = mant_gt && exp_eq && sign_eq;
        logic gt_mag    = sign_lt || gt_and1 || gt_and2;
        gt              = !eq && (both_neg ^ gt_mag);
    end                 : GT_OUTPUT

    always_comb begin   : LT_OUTPUT
        logic lt_and1   = exp_lt && sign_eq;
        logic lt_and2   = mant_lt && exp_eq && sign_eq;
        logic lt_mag    = sign_gt || lt_and1 || lt_and2;
        lt              = !eq && (both_neg ^ lt_mag);
    end                 : LT_OUTPUT

endmodule