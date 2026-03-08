`ifdef VERILATOR
    `include "src/alu_operators/addsub_pipe/addsub_valid_op.sv"
    `include "src/alu_operators/addsub_pipe/addsub_rounder.sv"
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/aligner.sv"
    `include "src/alu_operators/magcomp.sv"
    `include "src/alu_operators/normalizer.sv"
    // `include "src/alu_operators/rounder.sv"
    `include "src/alu_operators/fp_addsub_sign.sv"
    `include "include/param.sv"
    `include "include/typedefs.sv"
`endif

/*
    A: Align
    F: Format & AddSub
    N: Normalize & Sign Logic
    R: Round & Selector
*/

import typedefs::*;
module pipeuni_addsub #(
    parameter MWIDTH       = 52,                            // Double Precision Mantissa Width                         
    parameter EWIDTH       = 11,                           // Double Precision Exponent Width
    parameter GRSWIDTH     = 3,                             // Guard, Round, Sticky Bit
    parameter EFF_WIDTH    = MWIDTH + GRSWIDTH,             // Hidden Bit, Mantissa, Guard, Round Bits
    parameter FULL_WIDTH   = 2 + MWIDTH + GRSWIDTH         // Carry, Hidden Bit, Mantissa, GRS)
)(
    input   logic        clk,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    input   rm_t 	     rm_i,
    output  logic [63:0] out,
    output  logic        uf_o,
    output  logic        of_o,
    output  logic        nx_o,
    output  logic        nv_o
);

    // LOGIC FOR ISDOUBLE SIGNAL
    logic isDoubleORInt_IA;
    logic opa_mageq_opb_IA;
    always_comb begin
        isDoubleORInt_IA = &ctrl_i[2:1] || !ctrl_i[2];
        opa_mageq_opb_IA = opa_i[62:0] == opb_i[62:0];
    end

    /***********************************************************************************
                        START OF NAN AND INFINITY OUTPUT DETECTION
    ***********************************************************************************/

    logic nan_out;
    logic inf_out;
    logic nv;
    addsub_valid_op valid_op_checker (.opa_i(opa_i),
                                      .opb_i(opb_i),
                                      .ctrl_i(ctrl_i),
                                      .nan_out_o(nan_out),
                                      .inf_out_o(inf_out),
                                      .nv_o(nv));
    
    /***********************************************************************************
                         END OF NAN AND INFINITY OUTPUT DETECTION
    ***********************************************************************************/


    /***********************************************************************************
                                START OF MANTISSA ALIGNER
    ***********************************************************************************/

    // ALIGNS THE MANTISSA OF THE INPUTS TO EQUALIZE THEIR EXPONENTS
    logic [EFF_WIDTH : 0] aligned_a_net;
    logic [EFF_WIDTH : 0] aligned_b_net;
    logic [ EWIDTH-1 : 0] aligned_exp_net;
    aligner align      (.isDouble_i(isDoubleORInt_IA),
                        .manta_i(opa_i[51:0]),
                        .mantb_i(opb_i[51:0]),
                        .expa_i(opa_i[62:52]),
                        .expb_i(opb_i[62:52]),
                        .manta_o(aligned_a_net),
                        .mantb_o(aligned_b_net),
                        .exp_o(aligned_exp_net));

    // ALIGNER OUTPUT REGISTERS
    logic [EFF_WIDTH : 0] aligned_a_AF;
    logic [EFF_WIDTH : 0] aligned_b_AF;
    logic [ EWIDTH-1 : 0] aligned_exp_AF;
    always_ff @( posedge clk ) begin
        aligned_a_AF   <= aligned_a_net;
        aligned_b_AF   <= aligned_b_net;
        aligned_exp_AF <= aligned_exp_net;
    end

    /***********************************************************************************
                                  END OF MANTISSA ALIGNER
    ***********************************************************************************/

    logic isDoubleORInt_AF;
    logic opa_mageq_opb_AF;
    always_ff @( posedge clk ) begin
        isDoubleORInt_AF <= isDoubleORInt_IA;
        opa_mageq_opb_AF <= opa_mageq_opb_IA;
    end

    // ALIGN/FORMATTER: Pipeline Register
    logic [ 2:0] ctrl_AF;
    rm_t 	     rm_AF;
    logic        signA_AF;  
    logic        signB_AF;  
    always_ff @( posedge clk ) begin
        ctrl_AF          <= ctrl_i;
        rm_AF            <= rm_i;
        signA_AF         <= opa_i[63];
        signB_AF         <= opb_i[63];
    end

    logic nan_out_AF;
    logic inf_out_AF;
    logic nv_AF;
    always_ff @( posedge clk ) begin
        nan_out_AF       <= nan_out;
        inf_out_AF       <= inf_out;
        nv_AF            <= nv;
    end

    /***********************************************************************************
                     START OF MANTISSA FORMATTER & ADDER / SUBTRACTOR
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
        int_sub_mode    = (!ctrl_AF[2] && ctrl_AF[0]);
        fp_sub_mode     = ((ctrl_AF[2] && ctrl_AF[0]) ^ (signA_AF ^ signB_AF));
    end

    // ALIGNED MANTISSA COMPARATOR
    logic manta_lt_mantb_net;
    magcomp #(EFF_WIDTH+1) mantissa_comparator (.opa_i(aligned_a_AF),
                                                .opb_i(aligned_b_AF),
                                                .lt_o(manta_lt_mantb_net));

    // 1's COMPLEMENT DECISION
    logic                 getcomplement_a;
    logic                 getcomplement_b;
    always_comb begin
        getcomplement_a =  ctrl_AF[2] &&  manta_lt_mantb_net && fp_sub_mode;
        getcomplement_b = (ctrl_AF[2] && !manta_lt_mantb_net && fp_sub_mode) || int_sub_mode;
    end

    // 1's COMPLEMENTER
    logic [FULL_WIDTH - 1 : 0] comp_opa;
    logic [FULL_WIDTH - 1 : 0] comp_opb;
    always_comb begin
        comp_opa = {(FULL_WIDTH){getcomplement_a}} ^ {1'b0, aligned_a_AF};
        comp_opb = {(FULL_WIDTH){getcomplement_b}} ^ {1'b0, aligned_b_AF};
    end

    // PERFORMS ADDITION / SUBTRACTION
    logic [FULL_WIDTH-1:0] addsub_o_net;
    kogge #(FULL_WIDTH) addsub (   .opa_i(comp_opa),
                                    .opb_i(comp_opb),
                                    .cin_i(int_sub_mode || fp_sub_mode),
                                    .sum_o(addsub_o_net));

    /***********************************************************************************
                      END OF MANTISSA FORMATTER & ADDER / SUBTRACTOR
    ***********************************************************************************/

    // FORMATTER/NORMALIZER: Pipeline Registers
    logic [FULL_WIDTH-1:0] addsub_o_FN;
    always_ff @( posedge clk ) begin
        addsub_o_FN         <= addsub_o_net;
    end

    logic isDoubleORInt_FN;
    always_ff @( posedge clk ) begin
        isDoubleORInt_FN    <= isDoubleORInt_AF;
    end

    logic manta_lt_mantb_FN;
    always_ff @( posedge clk ) begin
        manta_lt_mantb_FN   <= manta_lt_mantb_net;
    end

    logic [ EWIDTH-1 : 0] aligned_exp_FN;
    always_ff @( posedge clk ) begin
        aligned_exp_FN      <= aligned_exp_AF;
    end

    logic [ 2:0] ctrl_FN;
    rm_t 	     rm_FN;
    logic        signA_FN;  
    logic        signB_FN;  
    logic        opa_mageq_opb_FN;
    always_ff @( posedge clk ) begin
        ctrl_FN             <= ctrl_AF;
        rm_FN               <= rm_AF;
        signA_FN            <= signA_AF;
        signB_FN            <= signB_AF;
        opa_mageq_opb_FN    <= opa_mageq_opb_AF;
    end

    logic nan_out_FN;
    logic inf_out_FN;
    logic nv_FN;
    always_ff @( posedge clk ) begin
        nan_out_FN          <= nan_out_AF;
        inf_out_FN          <= inf_out_AF;
        nv_FN               <= nv_AF;
    end


    /***********************************************************************************
                        START OF NORMALIZER & FLOATING POINT SIGN LOGIC
    ***********************************************************************************/

    // NORMALIZER
    logic [  MWIDTH-1:0] normalized_mant_net;
    logic [  EWIDTH-1:0] normalized_exp_net;
    logic [GRSWIDTH-1:0] normalized_grs_net;
    normalizer norm (   .isDouble_i(isDoubleORInt_FN),
                        .isInt_n(ctrl_FN[2]),
                        .unnormalized_i(addsub_o_FN),
                        .old_exp_i(aligned_exp_FN),
                        .normalized_o(normalized_mant_net),
                        .new_exp_o(normalized_exp_net),
                        .grs_o(normalized_grs_net));


    // FLOATING POINT SIGN LOGIC
    logic fp_sign_net;
    fp_addsub_sign sign_logic ( .signa_i(signA_FN),
                                .signb_i(signB_FN),
                                .rm_i(rm_FN),
                                .manta_lt_mantb_i(manta_lt_mantb_FN),
                                .mag_eq_i((opa_mageq_opb_FN)),
                                .mode_i(ctrl_FN[0]),
                                .sign_o(fp_sign_net));

    /***********************************************************************************
                        END OF NORMALIZER & FLOATING POINT SIGN LOGIC
    ***********************************************************************************/

    logic isDoubleORInt_NR;
    always_ff @( posedge clk ) begin
        isDoubleORInt_NR <= isDoubleORInt_FN;
    end

    logic [  MWIDTH-1:0] normalized_mant_NR;
    logic [  EWIDTH-1:0] normalized_exp_NR;
    logic [GRSWIDTH-1:0] normalized_grs_NR;
    always_ff @( posedge clk ) begin
        normalized_mant_NR <= normalized_mant_net;
        normalized_exp_NR  <= normalized_exp_net;
        normalized_grs_NR  <= normalized_grs_net;
    end

    logic fp_sign_NR;
    always_ff @( posedge clk ) begin
        fp_sign_NR <= fp_sign_net;
    end

    logic [ 2:0] ctrl_NR;
    rm_t 	     rm_NR;
    always_ff @( posedge clk ) begin
        ctrl_NR    <= ctrl_FN;
        rm_NR      <= rm_FN;
    end

    logic nan_out_NR;
    logic inf_out_NR;
    logic nv_NR;
    always_ff @( posedge clk ) begin
        nan_out_NR          <= nan_out_FN;
        inf_out_NR          <= inf_out_FN;
        nv_NR               <= nv_FN;
    end

    /***********************************************************************************
                                    START OF ROUNDER
    ***********************************************************************************/
    // ROUNDER
    logic [63:0] fp_o_net;
    logic overflow_net, inexact_net, underflow_net;
    addsub_rounder round ( 
                    .sign_i(fp_sign_NR),
                    .isDouble_i(isDoubleORInt_NR),
                    .rm_i(rm_NR),
                    .grs_i(normalized_grs_NR),
                    .unrounded_i(normalized_mant_NR),
                    .old_exp_i(normalized_exp_NR),
                    .nan_out_i(nan_out_NR),
                    .inf_out_i(inf_out_NR),
                    .fp_o(fp_o_net),
                    .of_o(of_o),
                    .uf_o(uf_o),
                    .nx_o(nx_o)
                    );

    // OUTPUT
    always_comb begin
        out = ctrl_NR[2] ? fp_o_net : {32'd0, fp_o_net[31:0]};
    end

    always_comb begin
        nv_o = nv_NR;
    end

endmodule