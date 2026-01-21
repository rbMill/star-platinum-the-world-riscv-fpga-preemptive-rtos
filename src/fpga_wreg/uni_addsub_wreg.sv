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

import typedefs::*;
module uni_addsub_wreg (
    input   logic        clk,
    input   logic [63:0] op_a,
    input   logic [63:0] op_b,
    input   logic [ 2:0] ctrl,
    input   rm_t 	     rm,
    output  logic [63:0] out,
    output  logic        uf,
    output  logic        of,
    output  logic        nx
);

    // INPUT REGISTERS
    logic [63:0] op_a_reg;
    logic [63:0] op_b_reg;
    logic [ 2:0] ctrl_reg;
    rm_t 	     rm_reg;
    always_ff @( posedge clk ) begin
        op_a_reg    <= op_a;
        op_b_reg    <= op_b;
        ctrl_reg    <= ctrl;
        rm_reg      <= rm;
    end

    // LOGIC FOR ISDOUBLE SIGNAL
    logic isDouble;
    always_ff @( posedge clk ) begin
        isDouble = &ctrl_reg[2:1];
    end

    /***********************************************************************************
                                START OF MANTISSA ALIGNER
    ***********************************************************************************/

    // ALIGNS THE MANTISSA OF THE INPUTS TO EQUALIZE THEIR EXPONENTS
    logic [EFF_WIDTH : 0] aligned_a_net;
    logic [EFF_WIDTH : 0] aligned_b_net;
    logic [ EWIDTH-1 : 0] aligned_exp_net;
    logic [EFF_WIDTH : 0] aligned_a_reg;
    logic [EFF_WIDTH : 0] aligned_b_reg;
    logic [ EWIDTH-1 : 0] aligned_exp_reg;
    aligner align      (.isDouble(isDouble || !ctrl_reg[2]),
                        .manta_i(op_a_reg[51:0]),
                        .mantb_i(op_b_reg[51:0]),
                        .expa_i(op_a_reg[62:52]),
                        .expb_i(op_b_reg[62:52]),
                        .manta_o(aligned_a_net),
                        .mantb_o(aligned_b_net),
                        .exp_o(aligned_exp_net));

    // ALIGNER OUTPUT REGISTERS
    always_ff @( posedge clk ) begin
        aligned_a_reg   <= aligned_a_net;
        aligned_b_reg   <= aligned_b_net;
        aligned_exp_reg <= aligned_exp_net;
    end

    /***********************************************************************************
                                  END OF MANTISSA ALIGNER
    ***********************************************************************************/


    /***********************************************************************************
                                START OF MANTISSA FORMATTER
    ***********************************************************************************/

    // MANTISSA ADDITION / SUBTRACTION DECISION
    logic fp_sub_mode;
    logic int_sub_mode;
    always_comb begin
        /*
            Subtraction: If int subtraction ctrl_reg[2,0] == 01
                         Or During FP Addition With Different Signs
                         Or During FP Subtraction with Same Signs
        */
        int_sub_mode    = (!ctrl_reg[2] && ctrl_reg[0]);
        fp_sub_mode     = ((ctrl_reg[2] && ctrl_reg[0]) ^ (op_a_reg[63] ^ op_b_reg[63]));
    end

    // ALIGNED MANTISSA COMPARATOR
    logic manta_lt_mantb;
    magcomp #(EFF_WIDTH+1) mantissa_comparator (.op_a(aligned_a_reg),
                                                .op_b(aligned_b_reg),
                                                .lt(manta_lt_mantb));

    // 1's COMPLEMENT DECISION
    logic                 getcomplement_a;
    logic                 getcomplement_b;
    always_comb begin
        getcomplement_a = ctrl_reg[2] &&  manta_lt_mantb && fp_sub_mode;
        getcomplement_b = (ctrl_reg[2] && !manta_lt_mantb && fp_sub_mode) || int_sub_mode;
    end

    // 1's COMPLEMENTER
    logic [FULL_WIDTH - 1 : 0] comp_opa;
    logic [FULL_WIDTH - 1 : 0] comp_opb;
    always_comb begin
        comp_opa = {(FULL_WIDTH){getcomplement_a}} ^ {1'b0, aligned_a_reg};
        comp_opb = {(FULL_WIDTH){getcomplement_b}} ^ {1'b0, aligned_b_reg};
    end

    /***********************************************************************************
                                END OF MANTISSA FORMATTER
    ***********************************************************************************/


    /***********************************************************************************
                            START OF MANTISSA ADDER/SUBTRACTOR
    ***********************************************************************************/

    // PERFORMS ADDITION / SUBTRACTION
    logic [FULL_WIDTH-1:0] addsub_o_net;
    logic [FULL_WIDTH-1:0] addsub_o_reg;
    kogge #(FULL_WIDTH) addsub (   .op_a(comp_opa),
                                    .op_b(comp_opb),
                                    .cin(int_sub_mode || fp_sub_mode),
                                    .sum(addsub_o_net));

    always_ff @( posedge clk ) begin
        addsub_o_reg <= addsub_o_net;
    end

    /***********************************************************************************
                             END OF MANTISSA ADDER/SUBTRACTOR
    ***********************************************************************************/


    /***********************************************************************************
                            START OF FLOATING POINT SIGN LOGIC
    ***********************************************************************************/
    
    // FLOATING POINT SIGN LOGIC
    logic fp_sign;
    fp_addsub_sign sign_logic ( .sign_a(op_a_reg[63]),
                                .sign_b(op_b_reg[63]),
                                .rm(rm),
                                .manta_lt_mantb(manta_lt_mantb),
                                .mag_eq((op_a_reg[62:0] == op_b_reg[62:0])),
                                .mode(ctrl_reg[0]),
                                .sign_o(fp_sign));

    /***********************************************************************************
                             END OF FLOATING POINT SIGN LOGIC
    ***********************************************************************************/


    /***********************************************************************************
                                   START OF NORMALIZER
    ***********************************************************************************/
    // NORMALIZER
    logic [  MWIDTH-1:0] normalized_mant_net;
    logic [  EWIDTH-1:0] normalized_exp_net;
    logic [GRSWIDTH-1:0] normalized_grs_net;
    logic [  MWIDTH-1:0] normalized_mant_reg;
    logic [  EWIDTH-1:0] normalized_exp_reg;
    logic [GRSWIDTH-1:0] normalized_grs_reg;
    normalizer norm (   .isDouble(isDouble),
                        .unnormalized(addsub_o_reg),
                        .old_exp(aligned_exp_reg),
                        .normalized(normalized_mant_net),
                        .new_exp(normalized_exp_net),
                        .grs_o(normalized_grs_net));

    always_ff @( posedge clk ) begin
        normalized_mant_reg <= normalized_mant_net;
        normalized_exp_reg  <= normalized_exp_net;
        normalized_grs_reg  <= normalized_grs_net;
    end

    /***********************************************************************************
                             END OF FLOATING POINT SIGN LOGIC
    ***********************************************************************************/


    /***********************************************************************************
                                    START OF ROUNDER
    ***********************************************************************************/
    // ROUNDER
    logic [63:0] fp_o_net;
    logic overflow_net, inexact_net, underflow_net;
    rounder round ( .sign(fp_sign),
                    .isDouble(isDouble),
                    .rm(rm_reg),
                    .grs_i(normalized_grs_reg),
                    .unrounded(normalized_mant_reg),
                    .old_exp(normalized_exp_reg),
                    .fp_o(fp_o_net),
                    .of(overflow_net),
                    .uf(underflow_net),
                    .nx(inexact_net)
                    );

    // OUTPUT
    always_ff @(posedge clk) begin
        out <= ctrl_reg[2] ? fp_o_net : {32'd0, addsub_o_reg[3 +: 32]};
    end
    // STATUS FLAGS
    always_ff @(posedge clk) begin
        of  <= overflow_net;
        uf  <= underflow_net;
        nx  <= inexact_net;
    end

endmodule