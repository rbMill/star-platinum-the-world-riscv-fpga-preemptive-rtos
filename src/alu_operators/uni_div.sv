`ifdef VERILATOR
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/int_div.sv"
    `include "src/alu_operators/div_exp.sv"
    `include "src/alu_operators/norm_div.sv"
    `include "src/alu_operators/rounder.sv"
    `include "include/param.sv"
    `include "include/typedefs.sv"
`endif 

import typedefs::*;
module uni_div #(
    parameter MWIDTH    = 53, 
    parameter GRS_WIDTH = 25,
    parameter MAX_ITER  = $clog2(MWIDTH+GRS_WIDTH) + 1
)(
    input   logic        clk,
    input   logic        en,
    input   logic        ack_i,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    input   rm_t         rm_i,
    output  logic [63:0] quo_o,
    output  logic [31:0] rem_o,
    output  logic [ 2:0] flags,
    output  logic        valid_o
);

    logic       quo_valid;
    logic [1:0] state;
    logic [1:0] next_state;
    always_ff @( posedge clk ) begin
        if (!en) begin
            state <= 0;
        end
        else begin
            state <= next_state;
        end
    end

    always_comb begin
        if (ctrl_i[2]) begin
            if (state == 2 && ack_i) begin
                next_state = 0;
            end
            else if (state == 2 && !ack_i) begin
                next_state = state;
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
            if (state == 1 && quo_valid && ack_i) begin
                next_state = 0;
            end
            else if (state == 1 && !ack_i) begin
                next_state = state;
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

    logic get2scomp_a;
    always_comb begin
        get2scomp_a = ~|ctrl_i[2:1] && opa_i[31];
    end

    logic get2scomp_b;
    always_comb begin
        get2scomp_b = ~|ctrl_i[2:1] && opb_i[31];
    end

    logic [31:0] opa_1s;
    always_comb begin
        if (ctrl_i[2:1] == 2'b10) begin
            opa_1s = {32{ get2scomp_a }} ^ opa_i[52 -: 24];
        end
        else begin
            opa_1s = {32{ get2scomp_a }} ^ opa_i;
        end
    end

    logic [31:0] opb_1s;
    always_comb begin
        if (ctrl_i[2:1] == 2'b10) begin
            opb_1s = {32{ get2scomp_b }} ^ opb_i[52 -: 24];
        end
        else begin
            opb_1s = {32{ get2scomp_b }} ^ opb_i;
        end
    end

    logic int_sign;
    always_comb begin
        int_sign = (opa_i[31] ^ opb_i[31] && ctrl_i == 0) || (opa_i[31] && ctrl_i == 1);
    end

    logic [31:0] opa2s_o;
    kogge #(32) opa_twos (
        .op_a(opa_1s),
        .op_b(0),
        .cin(get2scomp_a),
        .sum(opa2s_o));

    logic [31:0] opb2s_o;
    kogge #(32) opb_twos (
        .op_a(opb_1s),
        .op_b(0),
        .cin(get2scomp_b),
        .sum(opb2s_o));

    /**********************************************************************
                     END OF SIGNED TO UNSIGNED CONVERSION
    **********************************************************************/

    // TWO'S COMPLEMENT / DIVIDER: Pipeline Registers 1
    logic [52:0] u_opa;
    logic [52:0] u_opb;
    always_ff @( posedge clk ) begin
        if (!en) begin
            u_opa <= 0;
            u_opb <= 0;
        end
        else if (state == 0) begin
            if (ctrl_i[2:1] == 2'b11) begin
                u_opa <= {|opa_i[62:52], opa_i[51:32], opa2s_o[31:0]};
                u_opb <= {|opb_i[62:52], opb_i[51:32], opb2s_o[31:0]};
            end
            else if (ctrl_i[2:1] == 2'b10) begin
                u_opa <= {29'd0 , |opa_i[59:52], opa2s_o[22:0]};
                u_opb <= {29'd0 , |opb_i[59:52], opb2s_o[22:0]};
            end
            else begin
                u_opa <= {21'd0, opa2s_o[31:0]};
                u_opb <= {21'd0, opb2s_o[31:0]};
            end
        end
    end

    logic [2:0] ctrl_2D;
    rm_t        rm_2D;
    logic       sign_2D;
    always_ff @( posedge clk ) begin
        if (!en) begin
            ctrl_2D <= 0;
            rm_2D   <= RNE;
            sign_2D <= 0;
        end
        else if (state == 0) begin
            ctrl_2D <= ctrl_i;
            rm_2D   <= rm_i;
            sign_2D <= opa_i[63] ^ opb_i[63];
        end
    end

    /**********************************************************************
                              START OF DIVISION
    **********************************************************************/

    logic [52:0] quo_D;
    logic [31:0] rem_D;
    logic [10:0] exp_D;
    logic [ 2:0] grs_D;
    int_div #(.GRS_WIDTH(GRS_WIDTH), .MAX_ITER(MAX_ITER))
        div (
        .clk(clk),
        .en(en && |state),
        .ctrl_i(ctrl_2D),
        .ack_i(ack_i),
        .opa_i(u_opa),
        .opb_i(u_opb),
        .expa_i(opa_i[62:52]),
        .expb_i(opb_i[62:52]),
        .int_sign_i(int_sign),
        .quo_o(quo_D),
        .rem_o(rem_D),
        .exp_o(exp_D),
        .grs_o(grs_D),
        .valid_o(quo_valid));

    /**********************************************************************
                               END OF DIVISION
    **********************************************************************/

    // DIVIDER / ROUNDER: Pipeline Registers
    logic [51:0] norm_mant_DR;
    always_ff @( posedge clk ) begin
        if (!en) begin
            norm_mant_DR <= 0;
        end
        else if (state == 1) begin
            norm_mant_DR <= quo_D;
        end
    end

    logic [12:0] norm_exp_DR;
    always_ff @( posedge clk ) begin
        if (!en) begin
            norm_exp_DR <= 0;
        end
        else if (state == 1) begin
            norm_exp_DR <= exp_D;
        end
    end

    logic [2:0] norm_grs_DR;
    always_ff @( posedge clk ) begin
        if (!en) begin
            norm_grs_DR <= 0;
        end
        else if (state == 1) begin
            norm_grs_DR <= grs_D;
        end
    end

    logic isDouble_DR;
    rm_t  rm_DR;
    logic sign_DR;
    always_ff @( posedge clk ) begin
        if (!en) begin
            isDouble_DR <= 0;
            rm_DR       <= RNE;
            sign_DR     <= 0;
        end
        else if (state == 1) begin
            isDouble_DR <= &ctrl_2D[2:1];
            rm_DR       <= rm_2D;
            sign_DR     <= sign_2D;
        end
    end

    /**********************************************************************
                                START OF ROUNDER
    **********************************************************************/

    logic [63:0] fp_o;
    rounder round (
        .sign(sign_DR),
        .isDouble(isDouble_DR),
        .rm(rm_DR),
        .grs_i(norm_grs_DR),
        .unrounded(norm_mant_DR),
        .old_exp(norm_exp_DR),
        .fp_o(fp_o),
        .of(flags[2]),
        .uf(flags[1]),
        .nx(flags[0])
    );

    /**********************************************************************
                                 END OF ROUNDER
    **********************************************************************/

    /**********************************************************************
                            START OF OUTPUT LOGIC
    **********************************************************************/   

    always_comb begin
        valid_o = (state == 1 && quo_valid && !ctrl_i[2]) || (state == 2 && ctrl_i[2]);
    end

    always_comb begin
        if (state == 1 && quo_valid && !ctrl_i[2]) begin
            quo_o = quo_D;
            rem_o = rem_D;
        end
        else if (state == 2 && ctrl_i[2])begin
            quo_o = fp_o;
            rem_o = 0;
        end
        else begin
            quo_o = 0;
            rem_o = 0;
        end
    end

    /**********************************************************************
                             END OF OUTPUT LOGIC
    **********************************************************************/    

endmodule