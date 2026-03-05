`ifdef VERILATOR
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/addsub.sv"
    `include "src/alu_operators/magcomp.sv"
    `include "src/alu_operators/rounder.sv"
    `include "src/alu_operators/fp_addsub_sign.sv"
    `include "src/alu_operators/fma_pipe/fma_input_prep.sv"
    `include "src/alu_operators/fma_pipe/fma_valid_op.sv"
    `include "src/alu_operators/fma_pipe/dadda.sv"
    `include "src/alu_operators/fma_pipe/fma_mulsign.sv"
    `include "src/alu_operators/fma_pipe/fma_align.sv"
    `include "src/alu_operators/fma_pipe/fma_format_addsub.sv"
    `include "src/alu_operators/fma_pipe/fma_addsign.sv"
    `include "src/alu_operators/fma_pipe/fma_norm.sv"
    `include "include/param.sv"
    `include "include/typedefs.sv"
`endif

import typedefs::*;
module uni_fma #(
    parameter MWIDTH = 53,
    parameter EWIDTH = 11,
    parameter GRSWIDTH = 3
)(
    input   logic        clk,
    input   logic        rst_n,
    input   logic        ack_i,
    input   logic        valid_i,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [63:0] opc_i,
    input   logic [ 4:0] ctrl_i,
    input   rm_t         rm_i,
    output  logic [63:0] out_o,
    output  logic        valid_o,
    output  logic        ready_o,
    output  logic        of_o,
    output  logic        uf_o,
    output  logic        nx_o,
    output  logic        nv_o
);

    /*********************************************************
                    START OF INPUT PREPROCESSING
    *********************************************************/

    logic [31:0] prep_opa;
    logic [31:0] prep_opb;
    logic        int_mulsign;
    fma_input_prep input_prep ( .opa_i(opa_i),
                                .opb_i(opb_i),
                                .ctrl_i(ctrl_i),
                                .opa_o(prep_opa),
                                .opb_o(prep_opb),
                                .int_mulsign_o(int_mulsign));

    logic [63:0] op_checker_out;
    logic        op_checker_nv;
    logic        op_checker_isSpecial;
    fma_valid_op op_checker (   .opa_i(opa_i),
                                .opb_i(opb_i),
                                .opc_i(opc_i),
                                .ctrl_i(ctrl_i),
                                .out_o(op_checker_out),
                                .nv_o(op_checker_nv),
                                .isSpecial_o(op_checker_isSpecial));

    /*********************************************************
                     END OF INPUT PREPROCESSING
    *********************************************************/



    //////////////////////////////////////////////////////////
    /*             START OF PIPELINE 1 REGISTERS            */
    //////////////////////////////////////////////////////////

    logic          signa_P1;
    logic          signb_P1;
    logic          signc_P1;
    logic [12:  0] expab_P1;
    logic [10:  0] expc_P1;
    logic [ 0:-52] manta_P1;
    logic [ 0:-52] mantb_P1;
    logic [ 0:-52] mantc_P1;
    // logic [63:0] opc_P1;
    logic [ 4:  0] ctrl_P1;
    rm_t           rm_P1;
    logic          valid_P1;

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            signa_P1 <= 0;
            signb_P1 <= 0;
            signc_P1 <= 0;
        end
        else if (!valid_i) begin
            signa_P1 <= 0;
            signb_P1 <= 0;
            signc_P1 <= 0;
        end
        // else if (align_stall) begin
        //     signa_P1 <= signa_P1;
        //     signb_P1 <= signb_P1;
        //     signc_P1 <= signc_P1;
        // end
        else if (ctrl_i[4:2] == 3'b010) begin   // For Int Mul Ops
            signa_P1 <= int_mulsign;
            signb_P1 <= 0;
            signc_P1 <= 0;
        end
        else if (ctrl_i[4:2] == 3'b001) begin   // For FP AddSub
            signa_P1 <= opa_i[63];
            signb_P1 <= 0;
            signc_P1 <= opb_i[63];
        end
        else begin                              // For FP Mul and N/MAddSub
            signa_P1 <= opa_i[63];
            signb_P1 <= opb_i[63];
            signc_P1 <= opc_i[63];
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            expab_P1  <= 0;
        end
        else if (!valid_i) begin
            expab_P1  <= 0;
        end
        // else if (align_stall) begin
        //     expab_P1  <= expab_P1;
        // end
        else if (ctrl_i[4:3] == 0) begin
            expab_P1  <= opa_i[62:52];        // Store ExpA when Op is FP Add/Sub
        end
        else if (&ctrl_i[3:2]) begin
            expab_P1  <= prep_opb;            // Store ExpA + ExpB - Bias when Op is FP Mul or Mul-AddSub
        end
        else if (ctrl_i[4:3] == 2'b10) begin
            expab_P1  <= (~|opa_i[62:0] || ~|opb_i[62:0]) ? 0 : prep_opb;
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            expc_P1  <= 0;
        end
        else if (!valid_i) begin
            expc_P1  <= 0;
        end
        // else if (align_stall) begin
        //     expc_P1  <= expc_P1;
        // end
        else if (&ctrl_i[3:2]) begin
            expc_P1  <= 0;                  
        end
        else if (ctrl_i[4:3] == 2'b10) begin
            expc_P1  <= opc_i[62:52];       // Store ExpC when Op is FP N/MAddSub
        end
        else begin
            expc_P1  <= opb_i[62:52];
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            manta_P1 <= 0;
        end
        else if (!valid_i) begin
            manta_P1 <= 0;
        end
        // else if (align_stall) begin
        //     manta_P1 <= manta_P1;
        // end
        else if (ctrl_i[2] || ctrl_i[4]) begin
            manta_P1 <= {|opa_i[62:52], opa_i[51:0]};   // For FP Ops
        end
        else if (ctrl_i[3:2] == 2'b10) begin
            manta_P1 <= prep_opa;                       // For Integer Mul Ops
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            mantb_P1 <= 0;
        end
        else if (!valid_i) begin
            mantb_P1 <= 0;
        end
        // else if (align_stall) begin
        //     mantb_P1 <= mantb_P1;
        // end
        else if (&ctrl_i[3:2] || ctrl_i[4]) begin
            mantb_P1 <= {|opb_i[62:52], opb_i[51:0]};   // For FP Mul and N/MulAdd Ops
        end
        else if (ctrl_i[4:3] == 2'b00) begin
            mantb_P1 <= 1;                              // For FP AddSub (OpA*1) + OpB
        end
        else if (ctrl_i[4:2] == 3'b010) begin
            mantb_P1 <= prep_opb;                       // For Integer Mul
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            mantc_P1 <= 0;
        end
        else if (!valid_i) begin
            mantc_P1 <= 0;
        end
        // else if (align_stall) begin
        //     mantc_P1 <= mantc_P1;
        // end
        else if (ctrl_i[4:3] == 3'b00) begin
            mantc_P1 <= {|opb_i[62:52], opb_i[51:0]};   // For FP AddSub Ops
        end
        else if (ctrl_i[4:3] == 2'b01) begin
            mantc_P1 <= 0;                              // For Int/FP Mul Ops
        end
        else if (ctrl_i[4:3] == 2'b10) begin
            mantc_P1 <= {|opc_i[62:52], opc_i[51:0]};   // For FP MAddSub/NMAddSub
        end
    end

    // always_ff @( posedge clk or negedge rst_n ) begin
    //     if (!valid_i || !rst_n) begin
    //         opc_P1   <= 0;
    //     end
    //     // else if (align_stall) begin
    //     //     opc_P1   <= opc_P1;
    //     // end
    //     else if (ctrl_i[4:3] == 2'b00) begin
    //         opc_P1   <= opb_i;                          // For AddSub, opb is stored into opc
    //     end
    //     else if (ctrl_i[4:3] == 2'b01) begin
    //         opc_P1   <= 0;                              // For Mul, opc is 0
    //     end
    //     else if (ctrl_i[4:3] == 2'b10) begin
    //         opc_P1   <= opc_i;                          // For Fused, opc is stored into opc
    //     end
    // end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            ctrl_P1  <= 0;
            rm_P1    <= RNE;
            valid_P1 <= 0;
        end
        else if (!valid_i) begin
            ctrl_P1  <= 0;
            rm_P1    <= RNE;
            valid_P1 <= 0;
        end
        // else if (align_stall) begin
        //     ctrl_P1  <= ctrl_P1;
        //     rm_P1    <= rm_P1;
        //     valid_P1 <= valid_P1;
        // end
        else begin
            ctrl_P1  <= ctrl_i;
            rm_P1    <= rm_i;
            valid_P1 <= valid_i;
        end
    end 

    //////////////////////////////////////////////////////////
    /*              END OF PIPELINE 1 REGISTERS             */
    //////////////////////////////////////////////////////////

    /*********************************************************
       START OF MULTIPLACTION SIGN & MANTISSA MULTIPLICATION
    *********************************************************/

    logic signab_o;
    fma_mulsign signab (.signa_i(signa_P1),
                        .signb_i(signb_P1),
                        .ctrl_i (ctrl_P1),
                        .sign_o (signab_o));

    logic [1:-104] mul_o;
    dadda mul ( .opa_i(manta_P1),
                .opb_i(mantb_P1),
                .prod_o(mul_o));

    /*********************************************************
        END OF MULTIPLACTION SIGN & MANTISSA MULTIPLICATION
    *********************************************************/

    //////////////////////////////////////////////////////////
    /*            START OF PIPELINE 2 REGISTERS             */
    //////////////////////////////////////////////////////////

    logic            signab_P2;
    logic [12:    0] expab_P2;
    logic [ 1: -104] mantab_P2;
    logic            signc_P2;
    logic [10:    0] expc_P2;
    logic [ 1:  -52] mantc_P2;
    // logic [63:    0] opc_P2;
    logic [ 4:    0] ctrl_P2;
    rm_t             rm_P2;
    logic            valid_P2;

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            signab_P2 <= 0;
        end
        else if (!valid_P1) begin
            signab_P2 <= 0;
        end
        // else if (align_stall) begin
        //      signab_P2 <= signab_P2;
        // end
        else if (ctrl_i[4:3] == 2'b00) begin
            signab_P2 <= signa_P1;               // For AddSub, just copy the sign from opa
        end
        else if (ctrl_i[4] ^ ctrl_i[3]) begin
            signab_P2 <= signab_o;             // For Mul, store the signab_o
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            signc_P2 <= 0;
        end
        else if (!valid_P1) begin
            signc_P2 <= 0;
        end
        // else if (align_stall) begin
        //      signc_P2 <= signc_P2;
        // end
        else begin
            signc_P2 <= signc_P1;               
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            expab_P2  <= 0;
            expc_P2   <= 0;
        end
        else if (!valid_P1) begin
            expab_P2  <= 0;
            expc_P2   <= 0;
        end
        // else if (align_stall) begin
        //     expab_P2   <= expab_P2;
        //     expc_P2    <= expc_P2;
        // end
        else begin
            expab_P2  <= expab_P1;
            expc_P2   <= expc_P1;
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            mantab_P2  <= 0;
            mantc_P2   <= 0;
        end
        else if (!valid_P1) begin
            mantab_P2  <= 0;
            mantc_P2   <= 0;
        end
        // else if (align_stall) begin
        //     mantab_P2  <= mantab_P2; 
        //     mantc_P2   <= 0;
        // end
        else if (ctrl_P1[4:3] == 2'b00) begin
            mantab_P2  <= (~|expab_P1) ? {mul_o[-104 +: 53], 53'd0} : {1'b0, mul_o[-104 +: 53], 52'd0};
            mantc_P2   <= mantc_P1;
        end
        else begin
            mantab_P2  <= mul_o;
            mantc_P2   <= mantc_P1;
        end
    end

    // always_ff @( posedge clk or negedge rst_n ) begin
    //     if (!valid_P1 || !rst_n) begin
    //         opc_P2   <= 0;
    //     end
    //     // else if (align_stall) begin
    //     //     opc_P2   <= opc_P2; 
    //     // end
    //     else begin
    //         opc_P2   <= opc_P1;
    //     end
    // end 

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            ctrl_P2  <= 0;
            rm_P2    <= RNE;
            valid_P2 <= 0;
        end
        else if (!valid_P1) begin
            ctrl_P2  <= 0;
            rm_P2    <= RNE;
            valid_P2 <= 0;
        end
        // else if (align_stall) begin
        //     ctrl_P2  <= ctrl_P2;
        //     rm_P2    <= rm_P2;
        //     valid_P2 <= valid_P2;
        // end
        else begin
            ctrl_P2  <= ctrl_P1;
            rm_P2    <= rm_P1;
            valid_P2 <= valid_P1 && ((~(valid_P3 || valid_P4 || valid_P5) && ((~valid_P2 && (ctrl_P1[4:2] == 3'b010)) || (ctrl_P1[4:2] != 3'b010))) || (~valid_P2 && ctrl_P1 == 5'b01011));
        end
    end 

    //////////////////////////////////////////////////////////
    /*             END OF PIPELINE 2 REGISTERS              */
    //////////////////////////////////////////////////////////
    
    /*********************************************************
                    START OF MANTISSA ALIGNER
    *********************************************************/

    logic isDouble;
    always_comb begin
        isDouble = (ctrl_P2[4] && ctrl_P2[2]) || (!ctrl_P2[4] && &ctrl_P2[2:1]);
    end

    logic isInt;
    always_comb begin
        isInt    = ~(ctrl_P2[4] || ctrl_P2[2]);
    end

    logic isFPAddSub;
    always_comb begin
        isFPAddSub  = ctrl_P2[4:3] == 2'b00;
    end

    logic [ 0:-107] align_mantab;
    logic [ 0:-107] align_mantc;
    logic [11:   0] align_exp;
    logic           align_valid;
    logic           align_stall;
    logic           isSubnormFromNegExp;
    fma_align aligner ( .clk(clk),
                        .rst_n(rst_n),
                        .valid_i(valid_P2),
                        .isDouble_i(isDouble),
                        .isInt_i(isInt),
                        .isFPAddSub_i(isFPAddSub),
                        .manta_i(mantab_P2),
                        .mantb_i(mantc_P2),
                        .expa_i(expab_P2),
                        .expb_i(expc_P2),
                        .manta_o(align_mantab),
                        .mantb_o(align_mantc),
                        .exp_o(align_exp),
                        .isSubnormFromNegExp_o(isSubnormFromNegExp),
                        .valid_o(align_valid),
                        .stall_o(align_stall));

    /*********************************************************
                     END OF MANTISSA ALIGNER
    *********************************************************/

    //////////////////////////////////////////////////////////
    /*            START OF PIPELINE 3 REGISTERS             */
    //////////////////////////////////////////////////////////

    logic signab_P3;
    logic signc_P3;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            signab_P3 <= 0;
            signc_P3 <= 0;
        end
        else if (!align_valid) begin
            signab_P3 <= 0;
            signc_P3 <= 0;
        end
        // else if (align_stall) begin
        //     signab_P3 <= signab_P3;
        //     signc_P3 <= signc_P3;
        // end
        else begin
            signab_P3 <= signab_P2;
            signc_P3  <= signc_P2;
        end
    end

    logic [ 0:-107] mantab_P3;
    logic [ 0:-107] mantb_P3;
    logic [11:   0] expab_P3;
    logic [10:   0] expc_P3;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            mantab_P3   <= 0;
            mantb_P3    <= 0;
            expab_P3    <= 0;
            expc_P3     <= 0;
        end
        else if (!align_valid) begin
            mantab_P3   <= 0;
            mantb_P3    <= 0;
            expab_P3    <= 0;
            expc_P3     <= 0;
        end
        // else if (align_stall) begin
        //     mantab_P3    <= mantab_P3;
        //     mantb_P3     <= mantb_P3;
        //     expab_P3     <= expab_P3;
        //     expc_P3      <= expc_P3;
        // end
        else begin
            mantab_P3   <= align_mantab;
            mantb_P3    <= align_mantc;
            expab_P3    <= align_exp;
            expc_P3     <= expc_P2;
        end
    end

    // logic isSubnormFromNegExp_P3;
    // always_ff @( posedge clk or negedge rst_n ) begin
    //     if (!rst_n) begin
    //         isSubnormFromNegExp_P3 <= 0;    
    //     end
    //     else if (!align_valid) begin
    //         isSubnormFromNegExp_P3 <= 0;
    //     end
    //     else if (align_stall) begin
    //         isSubnormFromNegExp_P3 <= isSubnormFromNegExp_P3;
    //     end
    //     else begin
    //         isSubnormFromNegExp_P3 <= isSubnormFromNegExp;
    //     end
    // end

    logic [4:0] ctrl_P3;
    rm_t        rm_P3;
    logic       valid_P3;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            ctrl_P3  <= 0;
            rm_P3    <= RNE;
            valid_P3 <= 0;
        end
        else if (!align_valid) begin
            ctrl_P3  <= 0;
            rm_P3    <= RNE;
            valid_P3 <= 0;
        end
        else if (align_stall) begin
            ctrl_P3  <= ctrl_P3;
            rm_P3    <= rm_P3;
            valid_P3 <= valid_P3;
        end
        else begin
            ctrl_P3  <= ctrl_P2;
            rm_P3    <= rm_P2;
            valid_P3 <= align_valid;
        end
    end 

    //////////////////////////////////////////////////////////
    /*             END OF PIPELINE 3 REGISTERS              */
    //////////////////////////////////////////////////////////


    /*********************************************************
          START OF MANTISSA FORMATTER AND ADDER/SUBTRACTOR
    *********************************************************/
    logic [1:-107] format_addsub_o;
    logic          manta_lt_mantb;
    logic          manta_eq_mantb;
    fma_format_addsub format_addsub 
        (.signa_i(signab_P3),
         .signb_i(signc_P3),
         .manta_i(mantab_P3),
         .mantb_i(mantb_P3),
         .ctrl_i(ctrl_P3),
         .mant_o(format_addsub_o),
         .manta_lt_mantb_o(manta_lt_mantb),
         .manta_eq_mantb_o(manta_eq_mantb)
         );

    /*********************************************************
           END OF MANTISSA FORMATTER AND ADDER/SUBTRACTOR
    *********************************************************/


    //////////////////////////////////////////////////////////
    /*            START OF PIPELINE 4 REGISTERS             */
    //////////////////////////////////////////////////////////

    logic signab_P4;
    logic signc_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            signab_P4 <= 0;
            signc_P4  <= 0;
        end
        else if (!valid_P3) begin
            signab_P4 <= 0;
            signc_P4  <= 0;
        end
        // else if (align_stall) begin
        //     signab_P4 <= signab_P4;
        //     signc_P4 <= signc_P4;
        // end
        else begin
            signab_P4 <= signab_P3;
            signc_P4  <= signc_P3;
        end
    end

    logic [11:0] expab_P4;
    logic [10:0] expc_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            expab_P4   <= 0;
            expc_P4    <= 0;
        end
        else if (!valid_P3) begin
            expab_P4   <= 0;
            expc_P4    <= 0;
        end
        // else if (align_stall) begin
        //     expab_P4    <= expab_P4;
        //     expc_P4  <= expc_P4;
        // end
        else begin
            expab_P4      <= expab_P3;
            expc_P4  <= expc_P3;
        end
    end

    logic [1:-107] mant_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            mant_P4 <= 0;
        end
        else if (!valid_P3) begin
            mant_P4 <= 0;
        end
        // else if (align_stall) begin
        //     mant_P4 <= mant_P4;
        // end
        else begin
            mant_P4 <= format_addsub_o;
        end
    end

    logic manta_lt_mantb_P4;
    logic manta_eq_mantb_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            manta_lt_mantb_P4 <= 0;
            manta_eq_mantb_P4 <= 0;
        end
        else if (!valid_P3) begin
            manta_lt_mantb_P4 <= 0;
            manta_eq_mantb_P4 <= 0;
        end
        // else if (align_stall) begin
        //     manta_lt_mantb_P4 <= manta_lt_mantb_P4;
        //     manta_eq_mantb_P4 <= manta_eq_mantb_P4;
        // end
        else begin
            manta_lt_mantb_P4 <= manta_lt_mantb;
            manta_eq_mantb_P4 <= manta_eq_mantb;
        end
    end

    

    logic [4:0] ctrl_P4;
    rm_t        rm_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            ctrl_P4  <= 0;
            rm_P4    <= RNE;
        end
        else if (!valid_P3) begin
            ctrl_P4  <= 0;
            rm_P4    <= RNE;
        end
        // else if (align_stall) begin
        //     ctrl_P4  <= ctrl_P4;
        //     rm_P4    <= rm_P4;
        // end
        else begin
            ctrl_P4  <= ctrl_P3;
            rm_P4    <= rm_P3;
        end
    end 

    logic valid_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            valid_P4 <= 0;
        end
        else if (!valid_P3) begin
            valid_P4 <= 0;
        end
        else if (!align_stall) begin
            valid_P4 <= valid_P4;
        end
        else if (ctrl_P3[2] || ctrl_P3[4:3] == 2'b10) begin
            valid_P4 <= valid_P3;
        end
    end

    //////////////////////////////////////////////////////////
    /*             END OF PIPELINE 4 REGISTERS              */
    //////////////////////////////////////////////////////////


    /*********************************************************
          START OF SIGN LOGIC AND MANTISSA NORMALIZATION
    *********************************************************/
    logic fp_sub;
    always_comb begin
        fp_sub  = !ctrl_P4[3] && ctrl_P4[0]; 
    end

    logic isFPMul;
    always_comb begin
        isFPMul = ctrl_P4[4:2] == 3'b011;
    end

    logic addsub_sign_o;
    fma_addsign addsub_sign (.signa_i(signab_P4),
                             .signb_i(signc_P4),
                             .rm_i(rm_P4),
                             .isFPMul_i(isFPMul),
                             .mag_eq_i(manta_eq_mantb_P4),
                             .manta_lt_mantb_i(manta_lt_mantb_P4),
                             .mode_i(fp_sub),
                             .sign_o(addsub_sign_o));

    logic isDouble_norm;
    always_comb begin
        isDouble_norm = &ctrl_P4[2:1] || (ctrl_P4[4:2] == 3'b101); 
    end

    logic [51: 0] norm_mant;
    logic [10: 0] norm_exp;
    logic [-1:-3] norm_grs;
    fma_norm normalizer (.isDouble_i(isDouble_norm),
                         .unnormalized_i(mant_P4),
                         .isSubnormFromNegExp_i(isSubnormFromNegExp),
                         .old_exp_i(expab_P4),
                         .normalized_o(norm_mant),
                         .new_exp_o(norm_exp),
                         .grs_o(norm_grs));

    /*********************************************************
           END OF SIGN LOGIC AND MANTISSA NORMALIZATION
    *********************************************************/


    //////////////////////////////////////////////////////////
    /*            START OF PIPELINE 5 REGISTERS             */
    //////////////////////////////////////////////////////////

    logic         sign_P5;
    logic [10: 0] expab_P5;
    logic [51: 0] mant_P5;
    logic [-1:-3] grs_P5;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            sign_P5 <= 0;
            expab_P5  <= 0;
            mant_P5 <= 0;
            grs_P5  <= 0;
        end
        else if (!valid_P4) begin
            sign_P5 <= 0;
            expab_P5  <= 0;
            mant_P5 <= 0;
            grs_P5  <= 0;
        end
        // else if (align_stall) begin
        //     sign_P5 <= sign_P5;
        //     expab_P5  <= expab_P5 ;
        //     mant_P5 <= mant_P5;
        //     grs_P5  <= grs_P5;
        // end
        else begin
            sign_P5 <= addsub_sign_o;
            expab_P5  <= norm_exp;
            mant_P5 <= norm_mant;
            grs_P5  <= norm_grs;
        end
    end

    logic isDouble_P5;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            isDouble_P5 <= 0;
        end
        else if (!valid_P4) begin
            isDouble_P5 <= 0;
        end
        // else if (align_stall) begin
        //     isDouble_P5 <= isDouble_P5;
        // end
        else begin
            isDouble_P5 <= isDouble_norm;
        end
    end

    logic [4:0] ctrl_P5;
    rm_t        rm_P5;
    logic       valid_P5;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            ctrl_P5  <= 0;
            rm_P5    <= RNE;
            valid_P5 <= 0;
        end
        else if (!valid_P4) begin
            ctrl_P5  <= 0;
            rm_P5    <= RNE;
            valid_P5 <= 0;
        end
        // else if (align_stall) begin
        //     ctrl_P5  <= ctrl_P5;
        //     rm_P5    <= rm_P5;
        //     valid_P5 <= valid_P5;
        // end
        else begin
            ctrl_P5  <= ctrl_P4;
            rm_P5    <= rm_P4;
            valid_P5 <= valid_P4;
        end
    end

    //////////////////////////////////////////////////////////
    /*             END OF PIPELINE 5 REGISTERS              */
    //////////////////////////////////////////////////////////

    /*********************************************************
                        START OF ROUNDING
    *********************************************************/    

    logic [63:0] round_fp_o;
    logic        round_nx;
    logic        round_of;
    logic        round_uf;
    rounder rounder (.sign_i(sign_P5),
                     .isDouble_i(isDouble_P5),
                     .rm_i(rm_P5),
                     .grs_i(grs_P5),
                     .unrounded_i(mant_P5),
                     .old_exp_i(expab_P5),
                     .fp_o(round_fp_o),
                     .of_o(round_of),
                     .uf_o(round_uf),
                     .nx_o(round_nx));

    /*********************************************************
                         END OF ROUNDING
    *********************************************************/    

    /*********************************************************
    
                          OUTPUT  LOGIC

        If Op == Int AddSub or Int Comp
            -> out_o = prep_opa

        Else if Op == Int Mulh U
            -> out_o = mul_o[63:32]

        Else if Op == Int Mul
            -> out_o = format_addsub_o[31: 0]

        Else if Op == Int Mulh Signed
            -> out_o = format_addsub_o[63:32]

        Else 
            -> out_o = round_fp_o

    *********************************************************/   

    /*
        IMPORTANT NOTE: With this output logic configuration,
              the pipeline cannot be used to perform multiple sequential instructions.
              In order to do so, there must be a scheduler of output selection to determine
              which output has the highest priority of being outputted so that when hazards
              occurs, like at least 2 outputs becomes valid at the same time, 
              the ALU is capable of solving such problems.

              Also, to improve the throughput, the ALU can be equipped with internal
              data forwarding for instructions with dependencies.

              Hence, with this current design, the core can only perform 1 instruction at a time
    */

    always_comb begin
        if (op_checker_isSpecial) begin
            out_o   = op_checker_out;
            valid_o = valid_i;
        end
        else if (ctrl_i[4:1] == 4'd0 || ctrl_i[4:3] == 2'b11) begin
            out_o   = prep_opa;
            valid_o = valid_i;
        end
        else if (ctrl_i == 5'b01011) begin
            out_o   = mul_o[-72 +:32];
            valid_o = valid_P2;
        end
        else if (ctrl_i == 5'b01000) begin
            out_o   = format_addsub_o[-107 +: 32];
            valid_o = valid_P3;
        end
        else if (ctrl_i == 5'b01001 || ctrl_i == 5'b01010) begin
            out_o   = format_addsub_o[-75 +: 32];
            valid_o = valid_P3;
        end
        else begin
            out_o   = round_fp_o;
            valid_o = valid_P5;
        end
    end

    always_comb begin
        nv_o =  op_checker_isSpecial && op_checker_nv;
    end

    always_comb begin
        of_o = !op_checker_isSpecial && round_of;
        uf_o = !op_checker_isSpecial && round_uf;
        nx_o = !op_checker_isSpecial && round_nx;
    end

    always_comb begin
        ready_o = !align_stall;
    end

endmodule