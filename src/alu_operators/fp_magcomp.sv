`ifdef VERILATOR
    `include "src/alu_operators/magcomp.sv"
`endif 
/*

    INPUT: Double
        isDouble_i    = 1
        opa_i        = doubleA
        opb_i        = doubleB
        
    INPUT: Single
        isDouble_i    = 0
        opa_i        = {32'd0, singleA}
        opb_i        = {32'd0, singleB}

*/

module fp_magcomp #(
    localparam MWIDTH = 52,
    localparam EWIDTH = 11
) (
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic        isDouble_i,
    output  logic        gt_o,
    output  logic        lt_o,
    output  logic        eq_o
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
        mant_a  = isDouble_i ? opa_i[51: 0]    : opa_i[22: 0];
        mant_b  = isDouble_i ? opb_i[51: 0]    : opb_i[22: 0];
        exp_a   = isDouble_i ? opa_i[62:52]    : opa_i[30:23];
        exp_b   = isDouble_i ? opb_i[62:52]    : opb_i[30:23];
        sign_a  = isDouble_i ? opa_i[63   ]    : opa_i[31];
        sign_b  = isDouble_i ? opb_i[63   ]    : opb_i[31];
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
    magcomp #(EWIDTH) exponent_comp (   .opa_i(exp_a),
                                        .opb_i(exp_b),
                                        .gt_o(exp_gt),
                                        .lt_o(exp_lt),
                                        .eq_o(exp_eq) );

    // Compares Mantissa
    magcomp #(MWIDTH) mantissa_comp (   .opa_i(mant_a),
                                        .opb_i(mant_b),
                                        .gt_o(mant_gt),
                                        .lt_o(mant_lt),
                                        .eq_o(mant_eq) );


    always_comb begin   : CHECKS_IF_BOTH_ARE_NEGATIVE
        both_neg        = sign_a && sign_b;
    end                 : CHECKS_IF_BOTH_ARE_NEGATIVE

    always_comb begin   : EQ_OUTPUT
        logic zero      = (~|mant_a) && (~|mant_b) && (~|exp_a) && (~|exp_b);   // Considers -0 = +0
        logic equal     = mant_eq && exp_eq && sign_eq;
        eq_o              = zero || equal;
    end                 : EQ_OUTPUT

    always_comb begin   : GT_OUTPUT
        logic gt_and1   = exp_gt && sign_eq;
        logic gt_and2   = mant_gt && exp_eq && sign_eq;
        logic gt_mag    = sign_lt || gt_and1 || gt_and2;
        gt_o              = !eq_o && (both_neg ^ gt_mag);
    end                 : GT_OUTPUT

    always_comb begin   : LT_OUTPUT
        logic lt_and1   = exp_lt && sign_eq;
        logic lt_and2   = mant_lt && exp_eq && sign_eq;
        logic lt_mag    = sign_gt || lt_and1 || lt_and2;
        lt_o              = !eq_o && (both_neg ^ lt_mag);
    end                 : LT_OUTPUT

endmodule