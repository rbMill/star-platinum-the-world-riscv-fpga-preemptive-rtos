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
        opa_i = { DoubleA[Sign],   DoubleA[Exp],   DoubleA[Mantissa]}
        opb_i = { DoubleB[Sign],   DoubleB[Exp],   DoubleB[Mantissa]}
        out  = {doubleOut[Sign], doubleOut[Exp], DoubleOut[Mantissa]}
                      63         |----62:52---|  |-------51:0-------| 

    Input: Single
        opa_i = { singleA[Sign],  3'd0,  singleA[Exp],   SingleA[Mantissa],  29'd0}
        opb_i = { SingleB[Sign],  3'd0,  SingleB[Exp],   SingleB[Mantissa],  29'd0}
        out  = {SingleOut[Sign], 3'd0, SingleOut[Exp], SingleOut[Mantissa], 29'd0}
                      63         |-------62:52------|  |-----------51:0----------| 

    Input: Int
        opa_i = {32'd0, intA}
        opb_i = {32'd0, intB}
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
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    input   rm_t 	     rm_i,
    output  logic [63:0] out,
    output  logic        uf_o,
    output  logic        of_o,
    output  logic        nx_o
);

    // LOGIC FOR ISDOUBLE SIGNAL
    logic isDouble;
    always_comb begin
        isDouble = &ctrl_i[2:1];
    end

    // ALIGNS THE MANTISSA OF THE INPUTS TO EQUALIZE THEIR EXPONENTS
    logic [EFF_WIDTH : 0] aligned_a;
    logic [EFF_WIDTH : 0] aligned_b;
    logic [ EWIDTH-1 : 0] aligned_exp;
    aligner align ( .isDouble_i(isDouble || !ctrl_i[2]),
                    .manta_i(opa_i[51:0]),
                    .mantb_i(opb_i[51:0]),
                    .expa_i(opa_i[62:52]),
                    .expb_i(opb_i[62:52]),
                    .manta_o(aligned_a),
                    .mantb_o(aligned_b),
                    .exp_o(aligned_exp));

    // MANTISSA ADDITION / SUBTRACTION DECISION
    logic fp_sub_mode;
    logic int_sub_mode;
    always_comb begin
        /*
            Subtraction: If int subtraction ctrl_i[2,0] == 01
                         Or During FP Addition With Different Signs
                         Or During FP Subtraction with Same Signs
        */
        int_sub_mode    = (!ctrl_i[2] && ctrl_i[0]);
        fp_sub_mode     = ((ctrl_i[2] && ctrl_i[0]) ^ (opa_i[63] ^ opb_i[63]));
    end

    // ALIGNED MANTISSA COMPARATOR
    logic manta_lt_mantb;
    magcomp #(EFF_WIDTH+1) mantissa_comparator (.opa_i(aligned_a),
                                                .opb_i(aligned_b),
                                                .lt_o(manta_lt_mantb));

    // 1's COMPLEMENT DECISION
    logic                 getcomplement_a;
    logic                 getcomplement_b;
    always_comb begin
        getcomplement_a = ctrl_i[2] &&  manta_lt_mantb && fp_sub_mode;
        getcomplement_b = (ctrl_i[2] && !manta_lt_mantb && fp_sub_mode) || int_sub_mode;
    end

    // 1's COMPLEMENTER
    logic [FULL_WIDTH - 1 : 0] comp_opa;
    logic [FULL_WIDTH - 1 : 0] comp_opb;
    always_comb begin
        comp_opa = {(FULL_WIDTH){getcomplement_a}} ^ {1'b0, aligned_a};
        comp_opb = {(FULL_WIDTH){getcomplement_b}} ^ {1'b0, aligned_b};
    end

    // PERFORMS ADDITION / SUBTRACTION
    logic [FULL_WIDTH-1:0] addsub_o;
    kogge #(FULL_WIDTH) addsub (   .opa_i(comp_opa),
                                    .opb_i(comp_opb),
                                    .cin_i(int_sub_mode || fp_sub_mode),
                                    .sum_o(addsub_o));

    // FLOATING POINT SIGN LOGIC
    logic fp_sign;
    fp_addsub_sign sign_logic ( .signa_i(opa_i[63]),
                                .signb_i(opb_i[63]),
                                .rm_i(rm_i),
                                .manta_lt_mantb_i(manta_lt_mantb),
                                .mag_eq_i((opa_i[62:0] == opb_i[62:0])),
                                .mode_i(ctrl_i[0]),
                                .sign_o(fp_sign));

    // NORMALIZER
    logic [  MWIDTH-1:0] normalized_mant;
    logic [  EWIDTH-1:0] normalized_exp;
    logic [GRSWIDTH-1:0] normalized_grs;
    normalizer norm (   .isDouble_i(isDouble),
                        .unnormalized_i(addsub_o),
                        .isInt_n(ctrl_i[2]),
                        .old_exp_i(aligned_exp),
                        .normalized_o(normalized_mant),
                        .new_exp_o(normalized_exp),
                        .grs_o(normalized_grs));

    // ROUNDER
    logic [63:0] fp_o;
    logic overflow_buf, inexact_buf, underflow_buf;
    rounder round ( .sign_i(fp_sign),
                    .isDouble_i(isDouble),
                    .rm_i(rm_i),
                    .grs_i(normalized_grs),
                    .unrounded_i(normalized_mant),
                    .old_exp_i(normalized_exp),
                    .fp_o(fp_o),
                    .of_o(overflow_buf),
                    .uf_o(underflow_buf),
                    .nx_o(inexact_buf)
                    );

    // OUTPUT
    always_comb begin
        out = ctrl_i[2] ? fp_o : {32'd0, addsub_o[3 +: 32]};
    end
    // STATUS FLAGS
    always_comb begin
        of_o      = ctrl_i[2] && overflow_buf;
        uf_o      = ctrl_i[2] && underflow_buf;
        nx_o      = ctrl_i[2] && inexact_buf;
    end

endmodule
