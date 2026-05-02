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
    output  logic        of_o,
    output  logic        uf_o,
    output  logic        nx_o,
    output  logic        nv_o
);

    /* verilator hier_block */

    /*********************************************************
    
            TIMING REQUIREMENTS FOR EACH INSTRUCTIONS

                CTRL_i    INSTRUCTION       CYCLES
                00_000     INT32 ADD           1
                00_001     INT32 SUB           1
                00_100     FP32  ADD           5
                00_101     FP32  SUB           5
                00_110     FP64  ADD           5
                00_111     FP64  SUB           5

                01_000     INT32 MUL           1
                01_001     INT32 MULH          1
                01_010     INT32 MULSU         1
                01_011     INT32 MULU          1
                01_100     FP32  MUL           5
                01_110     FP64  MUL           5

                10_000     FP32 FMADD          5
                10_001     FP32 FMSUB          5
                10_010     FP32 FNMADD         5
                10_011     FP32 FNMSUB         5
                10_100     FP64 FMADD          5
                10_101     FP64 FMSUB          5
                10_110     FP64 FNMADD         5
                10_111     FP64 FNMSUB         5

                11_000     INT32 LT            1
                11_001     INT32 LTU           1
                11_010     INT32 GTEQ          1
                11_011     INT32 GTEQU         1
                11_100     INT32 EQ            1
                11_101     INT32 NEQ           1

    *********************************************************/

    /*********************************************************
                    START OF INPUT PREPROCESSING
    *********************************************************/

    logic isDouble;
    always_comb begin
        isDouble = (ctrl_i[4] && ctrl_i[2]) || (!ctrl_i[4] && &ctrl_i[2:1]);
    end

    logic [12:0] expcalc_2scompa_a;
    logic [12:0] expcalc_2scompa_b;
    logic [12:0] fpmul_exp;

    always_comb begin : blockName
        expcalc_2scompa_a = ~|opa_i[62:52] && |opa_i[51:0] ? 1 : opa_i[62:52];               // For FP Mult or Mul-Add
        expcalc_2scompa_b = ~|opb_i[62:52] && |opb_i[51:0] ? 1 : opb_i[62:52];    
        fpmul_exp = expcalc_2scompa_a + expcalc_2scompa_b - (isDouble ? 1023 : 127);
    end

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

    // VALID REGISTERS
    logic valid_P1;
    logic valid_P2;
    logic valid_P3;
    logic valid_P4;
    logic valid_P5;

    logic isMul;
    always_comb begin : ISMUL_LOGIC
        isMul = ^ctrl_i[4:3];
    end

    logic isIntAddSub;
    always_comb begin : ISINT_ADDSUB_LOGIC
        isIntAddSub = ctrl_i[4:2] == 3'd0;
    end

    logic isComp_intSub;
    always_comb begin : ISCOMP_LOGIC
        isComp_intSub = ctrl_i[4:3] == 2'b11 || (isIntAddSub && ctrl_i[0]);
    end

    logic isFPAddSub;
    always_comb begin : ISFP_ADDSUB_LOGIC
        isFPAddSub = ctrl_i[4:2] == 3'b001;
    end

    logic isMulU;
    always_comb begin : ISMULU_LOGIC
        isMulU = ctrl_i == 5'b01011;
    end

    logic isMulSU;
    always_comb begin : ISMULSU_LOGIC
        isMulSU = ctrl_i == 5'b01010;
    end

    logic isSignedMul;
    always_comb begin : IS_SIGNEDMUL_LOGIC
        isSignedMul = ctrl_i[4:1] == 4'b0100;
    end

    logic [53:0] mul_a;
    logic [53:0] mul_b;
    always_comb begin : MULTIPLIER_INPUTS
        if (isIntAddSub || isComp_intSub || isMulU) begin
            mul_a = {22'd0, opa_i[31:0]};
            mul_b = {21'd0, isComp_intSub, (opb_i[31:0] ^ {32{isComp_intSub}})};
        end
        else if (isSignedMul) begin
            mul_a = {{22{opa_i[31]}}, opa_i[31:0]};
            mul_b = {{22{opb_i[31]}}, opb_i[31:0]};
        end
        else if (isMulSU) begin
            mul_a = {{22{opa_i[31]}}, opa_i[31:0]};
            mul_b = { 22'd0         , opb_i[31:0]};
        end
        else if (isFPAddSub) begin
            mul_a = {1'b0, |opa_i[62:52], opa_i[51:0]};
            mul_b = 0;
        end
        else begin
            mul_a = {1'b0, |opa_i[62:52], opa_i[51:0]};
            mul_b = {1'b0, |opb_i[62:52], opb_i[51:0]};
        end
    end

    /*********************************************************
       START OF MULTIPLACTION SIGN & MANTISSA MULTIPLICATION
    *********************************************************/

    logic signab_o;
    fma_mulsign signab (
        .signa_i(opa_i[63]),
        .signb_i(opb_i[63]),
        .ctrl_i (ctrl_i),
        .sign_o (signab_o)
    );

    logic [1:-104] mul_o;
    mod_mul mul ( 
        .clk(clk),
        .rst_n(rst_n),
        .ack_i(ack_i),
        .valid_i(valid_i),
        .isMul_i(isMul),
        .isComp_i(isComp_intSub),
        .opa_i(mul_a),
        .opb_i(mul_b),
        .prod_o(mul_o)
    );

    /*********************************************************
        END OF MULTIPLACTION SIGN & MANTISSA MULTIPLICATION
    *********************************************************/


    //////////////////////////////////////////////////////////
    /*            START OF PIPELINE 1 REGISTERS             */
    //////////////////////////////////////////////////////////

    always_ff @( posedge clk ) begin
        if (!rst_n | !valid_i | ack_i) begin
            valid_P1 <= 0;
        end
        // else if (align_stall) begin
        //     valid_P1 <= valid_P1;
        // end
        else begin
            valid_P1 <= valid_i;
        end
    end 

    //////////////////////////////////////////////////////////
    /*             END OF PIPELINE 1 REGISTERS              */
    //////////////////////////////////////////////////////////


    /*********************************************************
                    START OF COMPARISON LOGIC
    *********************************************************/

    logic [32:0] diff_from_mul;
    logic altb, aeqb, isSignedComp;

    assign diff_from_mul = mul_o[-104 +: 33];
    assign isSignedComp  = ~(&ctrl_i[4:3] && ctrl_i[0]); 

    always_comb begin
        altb         = (!isSignedComp && diff_from_mul[32]) || (opa_i[31] && diff_from_mul[32]) ||
                       (!opb_i[31] && diff_from_mul[32]) || (isSignedComp && opa_i[31] && !opb_i[31]);  // K-MAP was used
        aeqb         = ~|diff_from_mul;
    end

    logic int_comp_result;
    always_comb begin
        case (ctrl_i[2:0])
            0, 1: int_comp_result =  altb; 
            2, 3: int_comp_result = ~altb; 
            4   : int_comp_result =  aeqb;
            5   : int_comp_result = ~aeqb;
            default: int_comp_result = 0;
        endcase
    end

    /*********************************************************
                     END OF COMPARISON LOGIC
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
    logic [ 4:    0] ctrl_P2;
    rm_t             rm_P2;
    logic            isDouble_P2;

    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            signab_P2 <= 0;
        end
        // else if (align_stall) begin
        //      signab_P2 <= signab_P2;
        // end
        else if (isFPAddSub) begin
            signab_P2 <= opa_i[63];             // For AddSub, just copy the sign from opa
        end
        else if (ctrl_i[4] ^ ctrl_i[3]) begin
            signab_P2 <= signab_o;              // For Mul and Mul-Add, store the signab_o
        end
    end

    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            signc_P2 <= 0;
        end
        // else if (align_stall) begin
        //      signc_P2 <= signc_P2;
        // end
        else if (isFPAddSub) begin
            signc_P2 <= opb_i[63];             // For AddSub, just copy the sign from opb
        end
        else begin
            signc_P2 <= opc_i[63] ^ (ctrl_i ==? 5'b10x1x);               
        end
    end


    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            expab_P2  <= 0;
        end
        // else if (align_stall) begin
        //     expab_P2  <= expab_P2;
        // end
        else if (isFPAddSub) begin
            expab_P2  <= opa_i[62:52];        // Store ExpA when Op is FP Add/Sub
        end
        else if (&ctrl_i[3:2]) begin
            expab_P2  <= fpmul_exp;            // Store ExpA + ExpB - Bias when Op is FP Mul
        end
        else if (ctrl_i[4:3] == 2'b10) begin
            expab_P2  <= (~|opa_i[62:0] || ~|opb_i[62:0]) ? 0 : fpmul_exp;
        end
    end

    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            expc_P2  <= 0;
        end
        // else if (align_stall) begin
        //     expc_P2  <= expc_P2;
        // end
        else if (&ctrl_i[3:2]) begin
            expc_P2  <= 0;                  
        end
        else if (ctrl_i[4:3] == 2'b10) begin
            expc_P2  <= opc_i[62:52];       // Store ExpC when Op is FP N/MAddSub
        end
        else begin
            expc_P2  <= opb_i[62:52];
        end
    end

    

    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            mantab_P2  <= 0;
        end
        // else if (align_stall) begin
        //     mantab_P2  <= mantab_P2; 
        // end
        else if (ctrl_i[4:3] == 2'b00) begin
            mantab_P2  <= (~|opa_i[62:52]) ? {mul_o[-104 +: 53], 53'd0} : {1'b0, mul_o[-104 +: 53], 52'd0};
        end
        else begin
            mantab_P2  <= mul_o;
        end
    end

    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            mantc_P2 <= 0;
        end
        // else if (align_stall) begin
        //     mantc_P2 <= mantc_P2;
        // end
        else if (ctrl_i[4:3] == 3'b00) begin
            mantc_P2 <= {|opb_i[62:52], opb_i[51:0]};   // For FP AddSub Ops
        end
        else if (ctrl_i[4:3] == 2'b01) begin
            mantc_P2 <= 0;                              // For Int/FP Mul Ops
        end
        else if (ctrl_i[4:3] == 2'b10) begin
            mantc_P2 <= {|opc_i[62:52], opc_i[51:0]};   // For FP MAddSub/NMAddSub
        end
    end

    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            ctrl_P2  <= 0;
            rm_P2    <= RNE;
        end
        // else if (align_stall) begin
        //     ctrl_P2  <= ctrl_P2;
        //     rm_P2    <= rm_P2;
        // end
        else begin
            ctrl_P2  <= ctrl_i;
            rm_P2    <= rm_i;
        end
    end 

    always_ff @( posedge clk   ) begin
        if (!rst_n | !valid_i | ack_i) begin
            valid_P2 <= 0;
        end
        // else if (align_stall) begin
        //     valid_P2 <= valid_P2;
        // end
        else begin
            valid_P2 <= valid_P1 & ((~(valid_P3 || valid_P4 || valid_P5) && ((ctrl_i[4:3] == 2'b10) || ((ctrl_i[4:3] != 2'b11) && (ctrl_i[2])))));
            // valid_P2 <= valid_i && ((~(valid_P3 || valid_P4 || valid_P5) && ((ctrl_i[4:3] == 2'b10) || ((ctrl_i[4:3] != 2'b11) && (ctrl_i[2])))));
        end
    end 

    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            isDouble_P2  <= 0;
        end
        // else if (align_stall) begin
        //     isDouble_P2  <= isDouble_P2;
        // end
        else begin
            isDouble_P2  <= isDouble;
        end
    end 

    //////////////////////////////////////////////////////////
    /*             END OF PIPELINE 2 REGISTERS              */
    //////////////////////////////////////////////////////////
    
    /*********************************************************
                    START OF MANTISSA ALIGNER
    *********************************************************/

    logic [ 0:-107] align_mantab;
    logic [ 0:-107] align_mantc;
    logic [11:   0] align_exp;
    logic           align_valid;
    logic           align_stall;
    logic           isSubnormFromNegExp;
    fma_align aligner ( .clk(clk),
                        .rst_n(rst_n),
                        .valid_i(valid_P2),
                        .rst_state_i(ack_i),
                        .isDouble_i(isDouble_P2),
                        // .isInt_i(isInt),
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
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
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
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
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

    logic [4:0] ctrl_P3;
    rm_t        rm_P3;
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            ctrl_P3  <= 0;
            rm_P3    <= RNE;
        end
        else if (!align_valid || ~valid_i) begin
            ctrl_P3  <= 0;
            rm_P3    <= RNE;
        end
        else if (align_stall) begin
            ctrl_P3  <= ctrl_P3;
            rm_P3    <= rm_P3;
        end
        else begin
            ctrl_P3  <= ctrl_P2;
            rm_P3    <= rm_P2;
        end
    end 

    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i || !align_valid || ack_i) begin
            valid_P3 <= 0;
        end
        // else if (ack_i & valid_P5) begin
        //     valid_P3 <= 0;
        // end
        else if (align_stall) begin
            valid_P3 <= valid_P3;
        end
        else begin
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
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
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
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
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
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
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
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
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
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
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

    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i || !valid_P3 || ack_i) begin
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

    logic [52: 0] norm_mant;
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
    logic [52: 0] mant_P5;
    logic [-1:-3] grs_P5;
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            sign_P5 <= 0;
            expab_P5  <= 0;
            mant_P5 <= 0;
            grs_P5  <= 0;
        end
        else if (~ack_i & valid_P5) begin
            sign_P5 <= sign_P5;
            expab_P5  <= expab_P5;
            mant_P5 <= mant_P5;
            grs_P5  <= grs_P5;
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
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            isDouble_P5 <= 0;
        end
        else if (~ack_i & valid_P5) begin
            isDouble_P5 <= isDouble_P5;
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
    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i) begin
            ctrl_P5  <= 0;
            rm_P5    <= RNE;
        end
        // else if (align_stall) begin
        //     ctrl_P5  <= ctrl_P5;
        //     rm_P5    <= rm_P5;
        //     valid_P5 <= valid_P5;
        // end
        else if (~ack_i & valid_P5) begin
            ctrl_P5  <= ctrl_P5;
            rm_P5    <= rm_P5;
        end
        else begin
            ctrl_P5  <= ctrl_P4;
            rm_P5    <= rm_P4;
        end
    end

    always_ff @( posedge clk   ) begin
        if (!rst_n || !valid_i || ack_i) begin
            valid_P5 <= 0;
        end
        else if (~ack_i & valid_P5) begin
            valid_P5 <= valid_P5;
        end
        // else if (align_stall) begin
        //     valid_P5 <= valid_P5;
        // end
        else begin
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
    fma_round rounder (.sign_i(sign_P5),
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

        Else if Op == Int MulU, MulH, MulSU
            -> out_o = mul_o[63:32]

        Else if Op == Int Mul
            -> out_o = mul_o[31: 0]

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
        if ( isIntAddSub ) begin                // Int AddSub
            out_o   = mul_o[-104 +:32];
            valid_o = valid_i;
        end
        else if ( isComp_intSub ) begin         // Int Compare
            out_o   = int_comp_result;
            valid_o = valid_i;
        end
        else if ( ctrl_i == 5'b01000 ) begin    // Int Mul
            out_o   = mul_o[-104 +:32];
            valid_o = valid_P1;
        end
        else if ((ctrl_i[4:2] == 3'b010) && |ctrl_i[1:0]) begin         // Int MulH, MulSU, IntMulU
            out_o   = mul_o[-72 +:32];
            valid_o = valid_P1;
        end
        else if (op_checker_isSpecial) begin
            out_o   = op_checker_out;
            valid_o = valid_i;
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

endmodule