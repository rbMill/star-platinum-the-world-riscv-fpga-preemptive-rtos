`ifdef VERILATOR
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/addsub.sv"
    `include "src/alu_operators/magcomp.sv"
    `include "src/alu_operators/rounder.sv"
    `include "src/alu_operators/fp_addsub_sign.sv"
    `include "src/alu_operators/fma_pipe/fma_input_prep.sv"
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
    output  logic        nx_o
);

    /*********************************************************
                    START OF INPUT PREPROCESSING
    *********************************************************/

    logic prep_opa_o;
    logic prep_opb_o;
    fma_input_prep input_prep ( .opa_i(opa_i),
                                .opb_i(opb_i),
                                .ctrl_i(ctrl_i),
                                .opa_o(prep_opa_o),
                                .opb_o(prep_opb_o));

    /*********************************************************
                     END OF INPUT PREPROCESSING
    *********************************************************/

    //////////////////////////////////////////////////////////
    /*             START OF PIPELINE 1 REGISTERS            */
    //////////////////////////////////////////////////////////

    logic        signa_P1;
    logic        signb_P1;
    logic [12:0] exp_P1;
    logic [52:0] manta_P1;
    logic [52:0] mantb_P1;
    logic [63:0] opc_P1;
    logic [ 4:0] ctrl_P1;
    rm_t         rm_P1;
    logic        valid_P1;

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_i || !rst_n) begin
            signa_P1 <= 0;
            signb_P1 <= 0;
        end
        else if (!align_stall) begin
            signa_P1 <= opa_i[63];
            signb_P1 <= opb_i[63];
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_i || !rst_n) begin
            exp_P1  <= 0;
        end
        else if (align_stall) begin
            exp_P1  <= exp_P1;
        end
        else if (ctrl_i[4:3] == 0) begin
            exp_P1  <= opa_i[62:52];       // Store ExpA when Op is FP Add/Sub
        end
        else if (&ctrl_i[3:2] || ctrl_i[4:3] == 2'b10) begin
            exp_P1  <= prep_opb_o;         // Store ExpA + ExpB - Bias when Op is FP Mul or Mul-AddSub
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_i || !rst_n) begin
            manta_P1 <= 0;
        end
        else if (align_stall) begin
            manta_P1 <= manta_P1;
        end
        else if (ctrl_i[2] || ctrl_i[4]) begin
            manta_P1 <= {|opa_i[62:52], opa_i[51:0]};   // For Floating Point Ops
        end
        else if (ctrl_i[3:2] == 2'b00 || ctrl_i[3:2] == 2'b01) begin
            manta_P1 <= prep_opa_o;                     // For Integer Ops
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_i || !rst_n) begin
            mantb_P1 <= 0;
        end
        else if (align_stall) begin
            mantb_P1 <= mantb_P1;
        end
        else if (&ctrl_i[3:2] || ctrl_i[4]) begin
            mantb_P1 <= {|opb_i[62:52], opb_i[51:0]};   // For Floating Point Mul Ops
        end
        else if (ctrl_i[4:3] == 2'b00) begin
            mantb_P1 <= 1;                              // For AddSub (OpA*1) + OpB
        end
        else if (ctrl_i[4:2] == 3'b010) begin
            mantb_P1 <= prep_opb_o;                     // For Integer Mul
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_i || !rst_n) begin
            opc_P1   <= 0;
        end
        else if (align_stall) begin
            opc_P1   <= opc_P1;
        end
        else if (ctrl_i[4:3] == 2'b00) begin
            opc_P1   <= opb_i;                          // For AddSub, opb is stored into opc
        end
        else if (ctrl_i[4:3] == 2'b01) begin
            opc_P1   <= 0;                              // For Mul, opc is 0
        end
        else if (ctrl_i[4:3] == 2'b10) begin
            opc_P1   <= opc_i;                          // For Fused, opc is stored into opc
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_i || !rst_n) begin
            ctrl_P1  <= 0;
            rm_P1    <= RNE;
            valid_P1 <= 0;
        end
        else if (align_stall) begin
            ctrl_P1  <= ctrl_P1;
            rm_P1    <= rm_P1;
            valid_P1 <= valid_P1;
        end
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

    logic mul_sign_o;
    fma_mulsign mul_sign (.signa_i(signa_P1),
                        .signb_i(signb_P1),
                        .ctrl_i (ctrl_P1),
                        .sign_o (mul_sign_o));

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

    logic            mul_sign_P2;
    logic [12:    0] mul_exp_P2;
    logic [ 1: -104] mul_mant_P2;
    logic [63:    0] opc_P2;
    logic [ 4:    0] ctrl_P2;
    rm_t             rm_P2;
    logic            valid_P2;

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P1 || !rst_n) begin
            mul_sign_P2 <= 0;
        end
        else if (align_stall) begin
            mul_sign_P2 <= mul_sign_P2;
        end
        else if (ctrl_i[4:3] == 2'b00) begin
            mul_sign_P2 <= signa_P1;               // For AddSub, just copy the sign from opa
        end
        else if (ctrl_i[4] ^ ctrl_i[3]) begin
            mul_sign_P2 <= mul_sign_o;             // For Mul, store the mul_sign_o
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P1 || !rst_n) begin
            mul_exp_P2 <= 0;
        end
        else if (align_stall) begin
            mul_exp_P2 <= mul_exp_P2;
        end
        else begin
            mul_exp_P2 <= exp_P1;
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P1 || !rst_n) begin
            mul_mant_P2 <= 0;
        end
        else if (align_stall) begin
            mul_mant_P2 <= mul_mant_P2; 
        end
        else begin
            mul_mant_P2 <= mul_sign_o;
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P1 || !rst_n) begin
            opc_P2   <= 0;
        end
        else if (align_stall) begin
            opc_P2   <= opc_P2; 
        end
        else begin
            opc_P2   <= opc_P1;
        end
    end 

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P1 || !rst_n) begin
            ctrl_P2  <= 0;
            rm_P2    <= RNE;
            valid_P2 <= 0;
        end
        else if (align_stall) begin
            ctrl_P2  <= ctrl_P2;
            rm_P2    <= rm_P2;
            valid_P2 <= valid_P2;
        end
        else begin
            ctrl_P2  <= ctrl_P1;
            rm_P2    <= rm_P1;
            valid_P2 <= valid_P1;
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

    logic [ 0:-107] align_manta;
    logic [ 0:-107] align_mantb;
    logic [11:   0] align_exp;
    logic           align_valid;
    logic           align_stall;
    fma_align aligner ( .clk(clk),
                        .rst_n(rst_n),
                        .valid_i(valid_P2),
                        .isDouble_i(isDouble),
                        .isInt_i(isInt),
                        .manta_i(mul_mant_P2),
                        .mantb_i(opc_P2[51:0]),
                        .expa_i(mul_exp_P2),
                        .expb_i(opc_P2[62:52]),
                        .manta_o(align_manta),
                        .mantb_o(align_mantb),
                        .exp_o(align_exp),
                        .valid_o(align_valid),
                        .stall_o(align_stall));

    /*********************************************************
                     END OF MANTISSA ALIGNER
    *********************************************************/

    //////////////////////////////////////////////////////////
    /*            START OF PIPELINE 3 REGISTERS             */
    //////////////////////////////////////////////////////////

    logic mul_sign_P3;
    logic opc_sign_P3;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P2 || !rst_n) begin
            mul_sign_P3 <= 0;
            opc_sign_P3 <= 0;
        end
        else if (align_stall) begin
            mul_sign_P3 <= mul_sign_P3;
            opc_sign_P3 <= opc_sign_P3;
        end
        else begin
            mul_sign_P3 <= mul_sign_P2;
            opc_sign_P3 <= opc_P2[63];
        end
    end

    logic [ 0:-107] manta_P3;
    logic [ 0:-107] mantb_P3;
    logic [11:   0] exp_P3;
    logic [10:   0] opc_exp_P3;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P2 || !rst_n) begin
            manta_P3    <= 0;
            mantb_P3    <= 0;
            exp_P3      <= 0;
            opc_exp_P3  <= 0;
        end
        else if (align_stall) begin
            manta_P3    <= manta_P3;
            mantb_P3    <= mantb_P3;
            exp_P3      <= exp_P3;
            opc_exp_P3  <= opc_exp_P3;
        end
        else begin
            manta_P3    <= align_manta;
            mantb_P3    <= align_mantb;
            exp_P3      <= align_exp;
            opc_exp_P3  <= opc_P2[62:52];
        end
    end

    logic [4:0] ctrl_P3;
    rm_t        rm_P3;
    logic       valid_P3;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P2 || !rst_n) begin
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
        (.signa_i(mul_sign_P3),
         .signb_i(opc_sign_P3),
         .manta_i(manta_P3),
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

    logic mul_sign_P4;
    logic opc_sign_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P3 || !rst_n) begin
            mul_sign_P4 <= 0;
            opc_sign_P4 <= 0;
        end
        else if (align_stall) begin
            mul_sign_P4 <= mul_sign_P4;
            opc_sign_P4 <= opc_sign_P4;
        end
        else begin
            mul_sign_P4 <= mul_sign_P3;
            opc_sign_P4 <= opc_sign_P3;
        end
    end

    logic [11:0] exp_P4;
    logic [10:0] opc_exp_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P3 || !rst_n) begin
            exp_P4      <= 0;
            opc_exp_P4  <= 0;
        end
        else if (align_stall) begin
            exp_P4      <= exp_P4;
            opc_exp_P4  <= opc_exp_P4;
        end
        else begin
            exp_P4      <= exp_P3;
            opc_exp_P4  <= opc_exp_P3;
        end
    end

    logic [1:-107] mant_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P3 || !rst_n) begin
            mant_P4 <= 0;
        end
        else if (align_stall) begin
            mant_P4 <= mant_P4;
        end
        else begin
            mant_P4 <= format_addsub_o;
        end
    end

    logic manta_lt_mantb_P4;
    logic manta_eq_mantb_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P3 || !rst_n) begin
            manta_lt_mantb_P4 <= 0;
            manta_eq_mantb_P4 <= 0;
        end
        else if (align_stall) begin
            manta_lt_mantb_P4 <= manta_lt_mantb_P4;
            manta_eq_mantb_P4 <= manta_eq_mantb_P4;
        end
        else begin
            manta_lt_mantb_P4 <= manta_lt_mantb;
            manta_eq_mantb_P4 <= manta_eq_mantb;
        end
    end

    logic [4:0] ctrl_P4;
    rm_t        rm_P4;
    logic       valid_P4;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P3 || !rst_n) begin
            ctrl_P4  <= 0;
            rm_P4    <= RNE;
            valid_P4 <= 0;
        end
        else if (align_stall) begin
            ctrl_P4  <= ctrl_P4;
            rm_P4    <= rm_P4;
            valid_P4 <= valid_P4;
        end
        else begin
            ctrl_P4  <= ctrl_P3;
            rm_P4    <= rm_P3;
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
    fma_addsign addsub_sign (.signa_i(mul_sign_P4),
                             .signb_i(opc_sign_P4),
                             .rm_i(rm_P4),
                             .isFPMul_i(isFPMul),
                             .mag_eq_i(manta_eq_mantb_P4 && (exp_P4 == opc_exp_P4)),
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
                         .old_exp_i(exp_P4),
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
    logic [10: 0] exp_P5;
    logic [51: 0] mant_P5;
    logic [-1:-3] grs_P5;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P4 || !rst_n) begin
            sign_P5 <= 0;
            exp_P5  <= 0;
            mant_P5 <= 0;
            grs_P5  <= 0;
        end
        else if (align_stall) begin
            sign_P5 <= sign_P5;
            exp_P5  <= exp_P5 ;
            mant_P5 <= mant_P5;
            grs_P5  <= grs_P5;
        end
        else begin
            sign_P5 <= addsub_sign_o;
            exp_P5  <= norm_exp;
            mant_P5 <= norm_mant;
            grs_P5  <= norm_grs;
        end
    end

    logic isDouble_P5;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P4 || !rst_n) begin
            isDouble_P5 <= 0;
        end
        else if (align_stall) begin
            isDouble_P5 <= isDouble_P5;
        end
        else begin
            isDouble_P5 <= isDouble_norm;
        end
    end

    logic [4:0] ctrl_P5;
    rm_t        rm_P5;
    logic       valid_P5;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!valid_P4 || !rst_n) begin
            ctrl_P5  <= 0;
            rm_P5    <= RNE;
            valid_P5 <= 0;
        end
        else if (align_stall) begin
            ctrl_P5  <= ctrl_P5;
            rm_P5    <= rm_P5;
            valid_P5 <= valid_P5;
        end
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
    rounder rounder (.sign_i(sign_P5),
                     .isDouble_i(isDouble_P5),
                     .rm_i(rm_P5),
                     .grs_i(grs_P5),
                     .unrounded_i(mant_P5),
                     .old_exp_i(exp_P5),
                     .fp_o(round_fp_o),
                     .of_o(of_o),
                     .uf_o(uf_o),
                     .nx_o(nx_o));

    /*********************************************************
                         END OF ROUNDING
    *********************************************************/    

    /*********************************************************
    
                          OUTPUT  LOGIC

        If Op == Int AddSub or Int Comp
            -> out_o = prep_opa_o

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
        if (ctrl_i[4:1] == 4'd0 || ctrl_i[4:3] == 2'b11) begin
            out_o   = prep_opa_o;
            valid_o = valid_i;
        end
        else if (ctrl_i == 5'b01011) begin
            out_o   = mul_o[-72 +:32];
            valid_o = valid_P1;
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
        ready_o = !align_stall;
    end


endmodule