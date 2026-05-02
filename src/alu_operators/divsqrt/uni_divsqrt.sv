import typedefs::*;
module uni_divsqrt #(
    parameter MWIDTH    = 53, 
    parameter GRS_WIDTH = 3,
    parameter MAX_ITER  = 9
)(
    input   logic        clk,
    input   logic        rst_n,
    input   logic        ack_i,
    input   logic        valid_i,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    input   rm_t         rm_i,
    output  logic [63:0] out_o,
    output  logic [ 4:0] flags_o,
    output  logic        valid_o
);

    /* verilator hier_block */

    // SPECIAL OPERATION SIGNALS
    logic [63:0] op_checker_result;
    logic        op_checker_isSpecial;
    logic        op_checker_isInvalidOp;
    logic        op_checker_intComp;
    logic        op_checker_nv;
    logic        op_checker_dz;
    logic        fsm_SpecialOrInvalidOp;

    // STATE SIGNALS
    logic [1:0] state;
    logic [1:0] next_state;

    // SIGNED TO UNSIGNED CONVERTER SIGNALS
    logic        get2scomp_a;
    logic        get2scomp_b;
    logic [31:0] opb_1s;
    logic [31:0] opa_1s;
    logic        int_sign;
    logic [31:0] opa2s_o;
    logic [31:0] opb2s_o;

    // SIGNED TO UNSIGNED CONVERTER / DIVSQRT INTERMEDIATE REGISTERS
    logic [52:0] u_opa;
    logic [52:0] u_opb;
    logic [ 2:0] ctrl_2D;
    rm_t         rm_2D;
    logic        sign_2D;
    logic        isDouble_2D;
    logic [10:0] expa;
    logic [10:0] expb;

    // DIVSQRT OUTPUTS
    logic [ 0:-52] quo_D;
    logic [10:  0] exp_D;
    logic [ 2:  0] grs_D;
    logic          quo_valid;

    // DIVSQRT / ROUNDER INTERMEDIATE REGISTERS
    logic [ 0: -52] norm_mant_DR;
    logic [12:  0]  norm_exp_DR;
    logic [ 2:  0]  norm_grs_DR;
    logic           isDouble_DR;
    rm_t            rm_DR;
    logic           sign_DR;

    // ROUNDER OUTPUTS
    logic [63:0] fp_o;
    logic [ 2:0] rounder_flags;

    /*********************************************************************************
                            START OF SPECIAL OPERATION CHECKER
    *********************************************************************************/

    divsqrt_special_op op_checker ( .valid_i(valid_i),
                                    .opa_i(opa_i),
                                    .opb_i(opb_i),
                                    .ctrl_i(ctrl_i),
                                    .result_o(op_checker_result),
                                    .isSpecial_o(op_checker_isSpecial),
                                    .isInvalidOp_o(op_checker_isInvalidOp),
                                    .intcomp_o(op_checker_intComp),
                                    .nv_o(op_checker_nv),
                                    .dz_o(op_checker_dz));

    always_comb begin : IS_SPECIAL_OR_INVALID_OP
        fsm_SpecialOrInvalidOp = op_checker_isSpecial || op_checker_isInvalidOp;
    end

    /*********************************************************************************
                             END OF SPECIAL OPERATION CHECKER
    *********************************************************************************/


    always_ff @( posedge clk ) begin    : UNI_DIVSQRT_STATE
        if (!rst_n | !valid_i | ack_i) begin
            state <= 0;
        end
        else begin
            state <= next_state;
        end
    end

    always_comb begin   : UNI_DIVSQRT_NEXT_STATE
        if (ctrl_i[2]) begin    
            if (fsm_SpecialOrInvalidOp) begin
                next_state = 0;
            end
            else if (state == 2) begin
                next_state = 0;
            end
            else if (state == 1 &&  quo_valid) begin
                next_state = 2;
            end
            else if (state == 1 && !quo_valid) begin
                next_state = state;
            end
            else if (state == 3) begin
                next_state = 0;
            end
            else begin
                next_state = state + 1;
            end
        end
        else begin
            if (fsm_SpecialOrInvalidOp) begin
                next_state = 0;
            end
            else if (state == 1 && quo_valid) begin
                next_state = 0;
            end
            else if (state == 1 && ~quo_valid) begin
                next_state = 1;
            end
            else if (state == 2 || state == 3) begin
                next_state = 0;
            end
            else begin
                next_state = state + 1;
            end
        end
    end

    /**********************************************************************
                    START OF SIGNED TO UNSIGNED CONVERSION
    **********************************************************************/

    always_comb begin   : COMPLEMENT_OPA_SIGNAL
        get2scomp_a = ~|ctrl_i[2:1] && opa_i[31];
    end

    always_comb begin   : COMPLEMENT_OPB_SIGNAL
        get2scomp_b = ~|ctrl_i[2:1] && opb_i[31];
    end

    always_comb begin   : ONES_COMPLEMENT_OPA_INPUT
        opa_1s = {32{ get2scomp_a }} ^ opa_i;
    end

    always_comb begin   : ONES_COMPLEMENT_OPB_INPUT
        opb_1s = {32{ get2scomp_b }} ^ opb_i;
    end

    always_comb begin   : INTEGER_SIGN
        int_sign = ((opa_i[31] ^ opb_i[31]) && (ctrl_i == 0)) || (opa_i[31] && ctrl_i == 1);
    end

    kogge #(32) opa_twos (
        .opa_i(opa_1s),
        .opb_i(0),
        .cin_i(get2scomp_a),
        .sum_o(opa2s_o));

    kogge #(32) opb_twos (
        .opa_i(opb_1s),
        .opb_i(0),
        .cin_i(get2scomp_b),
        .sum_o(opb2s_o));

    /**********************************************************************
                     END OF SIGNED TO UNSIGNED CONVERSION
    **********************************************************************/

    logic isSqrt;
    assign isSqrt = ctrl_i[2] && ctrl_i[0];

    // TWO'S COMPLEMENT / DIVIDER: Pipeline Registers 1
    always_ff @( posedge clk ) begin    : UNSIGNED_OPA_OPB_REGISTERS
        if (!rst_n || !valid_i) begin
            u_opa <= 0;
            u_opb <= 0;
        end
        else if (state == 0) begin
            if (isSqrt) begin                              
                u_opa <= {|opa_i[62:52], opa_i[51:32], opa2s_o[31:0]};
                u_opb <= {|opa_i[62:52], opa_i[51:32], opa2s_o[31:0]};
            end
            else if (ctrl_i[2]) begin
                u_opa <= {|opa_i[62:52], opa_i[51:32], opa2s_o[31:0]};
                u_opb <= {|opb_i[62:52], opb_i[51:32], opb2s_o[31:0]};
            end
            else begin
                u_opa <= {21'd0, opa2s_o[31:0]};
                u_opb <= {21'd0, opb2s_o[31:0]};
            end
        end
    end


    always_ff @( posedge clk ) begin    : CTRL_RM_SIGN_REGISTERS
        if (!rst_n || !valid_i) begin  
            ctrl_2D <= 0;
            rm_2D   <= RNE;
            sign_2D <= 0;
        end
        else if (state == 0) begin
            ctrl_2D <= ctrl_i;
            rm_2D   <= rm_i;
            sign_2D <= opa_i[63] ^ (opb_i[63] && !isSqrt);
        end
    end

    always_ff @( posedge clk ) begin    : ISDOUBLE_REGISTERS
        if (!rst_n || !valid_i) begin  
            isDouble_2D <= 0;
        end
        else if (state == 0) begin
            isDouble_2D <= &ctrl_i[2:1];
        end
    end

    always_comb begin : FP_EXPONENT
        if (isSqrt) begin
            expa = opa_i[62:52];
            expb = opa_i[62:52];
        end
        else begin
            expa = opa_i[62:52];
            expb = opb_i[62:52];
        end
    end

    /**********************************************************************
                              START OF DIVISION
    **********************************************************************/

    divsqrt #(.GRS_WIDTH(GRS_WIDTH), .MAX_ITER(MAX_ITER))
        div (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i && |state),
        .ctrl_i(ctrl_2D),
        .opa_i(u_opa),
        .opb_i(u_opb),
        .expa_i(expa),
        .expb_i(expb),
        .int_sign_i(int_sign),
        .isDouble_i(isDouble_2D),
        .quo_o(quo_D),
        .exp_o(exp_D),
        .grs_o(grs_D),
        .valid_o(quo_valid));

    /**********************************************************************
                               END OF DIVISION
    **********************************************************************/

    // DIVIDER / ROUNDER: Pipeline Registers
    always_ff @( posedge clk ) begin    : NORMALIZED_MANTISSA_REGISTER
        if (!rst_n || !valid_i) begin
            norm_mant_DR <= 0;
        end
        else if (state == 1) begin
            norm_mant_DR <= quo_D;
        end
    end

    always_ff @( posedge clk ) begin    : NORMALIZED_EXPONENT_REGISTER
        if (!rst_n || !valid_i) begin
            norm_exp_DR <= 0;
        end
        else if (state == 1) begin
            norm_exp_DR <= exp_D;
        end
    end

    always_ff @( posedge clk ) begin    : NORMALIZED_GRS_REGISTER
        if (!rst_n || !valid_i) begin
            norm_grs_DR <= 0;
        end
        else if (state == 1) begin
            norm_grs_DR <= grs_D;
        end
    end


    always_ff @( posedge clk ) begin    : ISDOUBLE_RM_SIGN_REGISTER
        if (!rst_n || !valid_i) begin
            isDouble_DR <= 0;
            rm_DR       <= RNE;
            sign_DR     <= 0;
        end
        else if (state == 1) begin
            isDouble_DR <= isDouble_2D;
            rm_DR       <= rm_2D;
            sign_DR     <= sign_2D;
        end
    end

    /**********************************************************************
                                START OF ROUNDER
    **********************************************************************/
    fma_round round (
        .sign_i(sign_DR),
        .isDouble_i(isDouble_DR),
        .rm_i(rm_DR),
        .grs_i(norm_grs_DR),
        .unrounded_i(norm_mant_DR),
        .old_exp_i(norm_exp_DR),
        .fp_o(fp_o),
        .of_o(rounder_flags[2]),
        .uf_o(rounder_flags[1]),
        .nx_o(rounder_flags[0])
    );

    /**********************************************************************
                                 END OF ROUNDER
    **********************************************************************/

    /**********************************************************************
                            START OF OUTPUT BUFFER
    **********************************************************************/   

    logic [63:0] result_reg;
    logic [ 4:0] flags_reg;
    logic        valid_o_reg;

    always_ff @( posedge clk ) begin
        if (~rst_n | ack_i) begin
            valid_o_reg <= 0;
        end
        else if (valid_o) begin
            valid_o_reg <= 1;
        end
    end

    always_ff @( posedge clk ) begin
        if (~rst_n | ack_i) begin
            result_reg <= 0;
            flags_reg  <= 0;
        end
        else if (valid_o) begin
            result_reg <= out_o;
            flags_reg  <= flags_o;
        end
    end

    /**********************************************************************
                              END OF OUTPUT BUFFER
    **********************************************************************/     

    /**********************************************************************
                            START OF OUTPUT LOGIC
    **********************************************************************/   

    always_comb begin   : OUTPUT_FINAL_VALID
        valid_o = valid_o_reg | ( fsm_SpecialOrInvalidOp || (state == 1 && quo_valid && !ctrl_i[2]) || (state == 2 && ctrl_i[2]) );
    end

    always_comb begin   : OUTPUT_FINAL
        if (valid_o_reg) begin
            out_o = result_reg;
        end
        else if (fsm_SpecialOrInvalidOp) begin
            out_o = op_checker_result;
        end
        else if (state == 1 && quo_valid && !ctrl_i[2]) begin
            out_o = quo_D[-52 +: 32];
        end
        else if (state == 2 && ctrl_i[2])begin
            out_o = fp_o;
        end
        else begin
            out_o = 0;
        end
    end

    always_comb begin   : OUTPUT_FLAGS
        if (valid_o_reg) begin
            flags_o = flags_reg;
        end
        else begin
            flags_o = {op_checker_nv, op_checker_dz, (rounder_flags & {3{~fsm_SpecialOrInvalidOp}})};
        end
    end

    /**********************************************************************
                             END OF OUTPUT LOGIC
    **********************************************************************/    

endmodule