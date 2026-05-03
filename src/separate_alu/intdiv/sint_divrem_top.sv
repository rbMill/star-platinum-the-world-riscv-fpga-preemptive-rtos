import typedefs::*;
module sint_divrem_top #(
    parameter MWIDTH    = 32, 
    parameter GRS_WIDTH = 3,
    parameter MAX_ITER  = 9
)(
    input   logic        clk,
    input   logic        rst_n,
    input   logic        ack_i,
    input   logic        valid_i,
    input   logic [31:0] opa_i,
    input   logic [31:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    output  logic [31:0] out_o,
    output  logic        valid_o
);

    /* verilator hier_block */

    // SPECIAL OPERATION SIGNALS
    logic [31:0] op_checker_result;
    logic        op_checker_isSpecial;
    logic        op_checker_intComp;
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

    /*********************************************************************************
                            START OF SPECIAL OPERATION CHECKER
    *********************************************************************************/

    sint_divrem_special_op op_checker ( .valid_i(valid_i),
                                    .opa_i(opa_i),
                                    .opb_i(opb_i),
                                    .ctrl_i(ctrl_i),
                                    .result_o(op_checker_result),
                                    .isSpecial_o(op_checker_isSpecial),
                                    .intcomp_o(op_checker_intComp)
                                    );

    always_comb begin : IS_SPECIAL_OR_INVALID_OP
        fsm_SpecialOrInvalidOp = op_checker_isSpecial;
    end

    /*********************************************************************************
                             END OF SPECIAL OPERATION CHECKER
    *********************************************************************************/


    always_ff @( posedge clk ) begin    : UNI_DIVSQRT_STATE
        if (!rst_n || !valid_i || ack_i) begin
            state <= 0;
        end
        else begin
            state <= next_state;
        end
    end

    always_comb begin   : UNI_DIVSQRT_NEXT_STATE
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
            u_opa <= {21'd0, opa2s_o[31:0]};
            u_opb <= {21'd0, opb2s_o[31:0]};
        end
    end

    always_ff @( posedge clk ) begin    : CTRL_RM_SIGN_REGISTERS
        if (!rst_n || !valid_i) begin  
            ctrl_2D <= 0;
        end
        else if (state == 0) begin
            ctrl_2D <= ctrl_i;
        end
    end

    /**********************************************************************
                              START OF DIVISION
    **********************************************************************/

    sint_divrem #(.GRS_WIDTH(GRS_WIDTH), .MAX_ITER(MAX_ITER))
        div (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i && |state),
        .ctrl_i(ctrl_2D),
        .opa_i(u_opa),
        .opb_i(u_opb),
        .int_sign_i(int_sign),
        .quo_o(quo_D),
        .valid_o(quo_valid));

    /**********************************************************************
                               END OF DIVISION
    **********************************************************************/

    /**********************************************************************
                            START OF OUTPUT BUFFER
    **********************************************************************/   

    logic [31:0] result_reg;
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
        end
        else if (valid_o) begin
            result_reg <= out_o;
        end
    end

    /**********************************************************************
                              END OF OUTPUT BUFFER
    **********************************************************************/   

    /**********************************************************************
                            START OF OUTPUT LOGIC
    **********************************************************************/   

    always_comb begin   : OUTPUT_FINAL_VALID
        valid_o = valid_o_reg || fsm_SpecialOrInvalidOp || quo_valid;
    end

    always_comb begin   : OUTPUT_FINAL
        if (valid_o_reg) begin
            out_o = result_reg;
        end
        else if (fsm_SpecialOrInvalidOp) begin
            out_o = op_checker_result;
        end
        else begin
            out_o = quo_D;
        end
    end

    /**********************************************************************
                             END OF OUTPUT LOGIC
    **********************************************************************/    

endmodule