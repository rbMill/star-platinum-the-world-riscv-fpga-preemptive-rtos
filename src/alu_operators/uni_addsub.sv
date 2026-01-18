`ifdef VERILATOR
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/aligner.sv"
    `include "src/alu_operators/magcomp.sv"
    `include "src/alu_operators/normalizer.sv"
    `include "src/alu_operators/rounder.sv"
    `include "src/alu_operators/fp_addsub_sign.sv"
    `include "include/param.sv"
    `include "include/typedefs.sv"
`endif 

/*

    INPUT: Double
        op_a = { DoubleA[Sign],   DoubleA[Exp],   DoubleA[Mantissa]}
        op_b = { DoubleB[Sign],   DoubleB[Exp],   DoubleB[Mantissa]}
        out  = {doubleOut[Sign], doubleOut[Exp], DoubleOut[Mantissa]}
                      63         |----62:52---|  |-------51:0-------| 

    Input: Single
        op_a = { singleA[Sign],  3'd0,  singleA[Exp],   SingleA[Mantissa],  29'd0}
        op_b = { SingleB[Sign],  3'd0,  SingleB[Exp],   SingleB[Mantissa],  29'd0}
        out  = {SingleOut[Sign], 3'd0, SingleOut[Exp], SingleOut[Mantissa], 29'd0}
                      63         |-------62:52------|  |-----------51:0----------| 

    Input: Int
        op_a = {32'd0, intA}
        op_b = {32'd0, intB}
        out  = {32'd0,  out}

    CTRL:
        0 - Integer Addition
        1 - Integer Subtraction
        2 - FP Single Addition
        3 - FP Single Subtraction
        4 - FP Double Addition
        5 - FP Double Subtraction
        
*/

import typedefs::*;
module uni_addsub #(
    parameter MWIDTH       = 52,                            // Double Precision Mantissa Width                         
    parameter EWIDTH       = 11,                           // Double Precision Exponent Width
    parameter GRSWIDTH     = 3,                             // Guard, Round, Sticky Bit
    parameter EFF_WIDTH    = MWIDTH + GRSWIDTH,             // Hidden Bit, Mantissa, Guard, Round Bits
    parameter FULL_WIDTH   = 2 + MWIDTH + GRSWIDTH         // Carry, Hidden Bit, Mantissa, GRS)
)(
    input   logic [63:0] op_a,
    input   logic [63:0] op_b,
    input   logic [ 2:0] ctrl,
    input   rm_t 	     rm,
    output  logic [63:0] out,
    output  logic uf,
    output  logic of,
    output  logic nx
);

    // LOGIC FOR ISDOUBLE SIGNAL
    logic isDouble;
    always_comb begin
        isDouble = &ctrl[2:1];
    end

    // ALIGNS THE MANTISSA OF THE INPUTS TO EQUALIZE THEIR EXPONENTS
    logic [EFF_WIDTH : 0] aligned_a;
    logic [EFF_WIDTH : 0] aligned_b;
    logic [ EWIDTH-1 : 0] aligned_exp;
    aligner align ( .isDouble(isDouble),
                    .manta_i(op_a[51:0]),
                    .mantb_i(op_b[51:0]),
                    .expa_i(op_a[62:52]),
                    .expb_i(op_b[62:52]),
                    .manta_o(aligned_a),
                    .mantb_o(aligned_b),
                    .exp_o(aligned_exp));


    // ASSIGNS THE OPERANDS WHETHER THEY ARE INT OR FP
    logic [FULL_WIDTH-1: 0] addsub_opa;
    logic [FULL_WIDTH-1: 0] addsub_opb;
    always_comb begin
        addsub_opa = ctrl[2] ? {1'b0, aligned_a} : op_a;
        addsub_opb = ctrl[2] ? {1'b0, aligned_b} : op_b;
    end

    // MANTISSA ADDITION / SUBTRACTION DECISION
    logic fp_sub_mode;
    logic int_sub_mode;
    always_comb begin
        /*
            Subtraction: If int subtraction ctrl[2,0] == 01
                         Or During FP Addition With Different Signs
                         Or During FP Subtraction with Same Signs
        */
        int_sub_mode    = (!ctrl[2] && ctrl[0]);
        fp_sub_mode     = ((ctrl[2] && ctrl[0]) ^ (op_a[63] ^ op_b[63]));
    end

    // ALIGNED MANTISSA COMPARATOR
    logic manta_lt_mantb;
    magcomp #(EFF_WIDTH+1) mantissa_comparator (.op_a(aligned_a),
                                                .op_b(aligned_b),
                                                .lt(manta_lt_mantb));

    // 1's COMPLEMENT DECISION
    logic                 getcomplement_a;
    logic                 getcomplement_b;
    always_comb begin
        getcomplement_a = ctrl[2] &&  manta_lt_mantb && fp_sub_mode;
        getcomplement_b = (ctrl[2] && !manta_lt_mantb && fp_sub_mode) || int_sub_mode;
    end

    // 1's COMPLEMENTER
    logic [FULL_WIDTH - 1 : 0] comp_opa;
    logic [FULL_WIDTH - 1 : 0] comp_opb;
    always_comb begin
        comp_opa = {(FULL_WIDTH){getcomplement_a}} ^ addsub_opa;
        comp_opb = {(FULL_WIDTH){getcomplement_b}} ^ addsub_opb;
    end

    // PERFORMS ADDITION / SUBTRACTION
    logic [FULL_WIDTH-1:0] addsub_o;
    kogge #(FULL_WIDTH) addsub (   .op_a(comp_opa),
                                    .op_b(comp_opb),
                                    .cin(int_sub_mode || fp_sub_mode),
                                    .sum(addsub_o));

    // FLOATING POINT SIGN LOGIC
    logic fp_sign;
    fp_addsub_sign sign_logic ( .sign_a(op_a[63]),
                                .sign_b(op_b[63]),
                                .rm(rm),
                                .manta_lt_mantb(manta_lt_mantb),
                                .mag_eq((op_a[62:0] == op_b[62:0])),
                                .mode(ctrl[0]),
                                .sign_o(fp_sign));

    // NORMALIZER
    logic [  MWIDTH-1:0] normalized_mant;
    logic [  EWIDTH-1:0] normalized_exp;
    logic [GRSWIDTH-1:0] normalized_grs;
    normalizer norm (   .isDouble(isDouble),
                        .unnormalized(addsub_o),
                        .old_exp(aligned_exp),
                        .normalized(normalized_mant),
                        .new_exp(normalized_exp),
                        .grs_o(normalized_grs));

    // ROUNDER
    logic [63:0] fp_o;
    logic overflow_buf, inexact_buf, underflow_buf;
    rounder round ( .sign(fp_sign),
                    .isDouble(isDouble),
                    .rm(rm),
                    .grs_i(normalized_grs),
                    .unrounded(normalized_mant),
                    .old_exp(normalized_exp),
                    .fp_o(fp_o),
                    .of(overflow_buf),
                    .uf(underflow_buf),
                    .nx(inexact_buf)
                    );

    // OUTPUT
    always_comb begin
        out = ctrl[2] ? fp_o : {32'd0, addsub_o[31:0]};
    end
    // STATUS FLAGS
    always_comb begin
        of      = ctrl[2] && overflow_buf;
        uf      = ctrl[2] && underflow_buf;
        nx      = ctrl[2] && inexact_buf;
    end

endmodule
