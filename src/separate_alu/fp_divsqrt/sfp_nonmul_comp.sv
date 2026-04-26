module sfp_nonmul_comp #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic                              isDouble_i,
    input   logic                              get_sqrtP1_i,
    input   logic                              get_sqrtM1_i,
    input   logic [ 1:                     -1] whichQuo_i,
    input   logic [  0:   -(MWIDTH+GRS_WIDTH)] sqrt_i,
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] rem_i,
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] den53_24_i,
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] den54_25_i,
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] den55_26_i,
    output  logic [  0:   -(MWIDTH+GRS_WIDTH)] sqrtP1_M1_o,
    output  logic                              lt_o,                           
    output  logic                              eq_o                           
);  

    // CSA SIGNALS
    logic [-53: -2*(MWIDTH+GRS_WIDTH)] csa1_sum;
    logic [-53: -2*(MWIDTH+GRS_WIDTH)] csa1_carry;
    logic [-53: -2*(MWIDTH+GRS_WIDTH)] csa2_sum;
    logic [-53: -2*(MWIDTH+GRS_WIDTH)] csa2_carry;

    // CARRY SIGNAL
    logic carry;

    // KOGGE SIGNAL
    logic [-53: -2*(MWIDTH+GRS_WIDTH)] kogge_sum;

    csa #(60) csa1 (
        .opa_i(rem_i),
        .opb_i(den54_25_i),
        .opc_i(den55_26_i),
        .sum_o(csa1_sum),
        .carry_o(csa1_carry)
    );

    csa #(60) csa2 (
        .opa_i(den53_24_i),
        .opb_i(csa1_sum),
        .opc_i({csa1_carry, 1'b1}),
        .sum_o(csa2_sum),
        .carry_o(csa2_carry)
    );

    assign carry = whichQuo_i[1] || get_sqrtM1_i && ~get_sqrtP1_i;

    logic [-53: -2*(MWIDTH+GRS_WIDTH)] kogge_opa;
    logic [-53: -2*(MWIDTH+GRS_WIDTH)] kogge_opb;

    logic [  0:   -(MWIDTH+GRS_WIDTH)] formatted_sqrt_inc_dec;

    always_comb begin
        formatted_sqrt_inc_dec[  0:-23] = 0;
        formatted_sqrt_inc_dec[    -24] = !isDouble_i;
        formatted_sqrt_inc_dec[-25:-52] = 0;
        formatted_sqrt_inc_dec[    -53] = isDouble_i;
        formatted_sqrt_inc_dec[-54:-56] = 0;
    end

    always_comb begin
        if (get_sqrtP1_i) begin
            kogge_opa = {sqrt_i[0:-24], sqrt_i[-25:-MWIDTH] & {29{isDouble_i}}, 3'd0};
            kogge_opb = formatted_sqrt_inc_dec;
        end
        else if (get_sqrtM1_i) begin
            kogge_opa = {sqrt_i[0:-24], sqrt_i[-25:-MWIDTH] & {29{isDouble_i}}, 3'd0};
            kogge_opb = ~formatted_sqrt_inc_dec;
        end
        else begin
            kogge_opa = csa2_sum;
            kogge_opb = {csa2_carry, 1'b1};
        end
    end

    kogge #(60) kogge (
        .opa_i(kogge_opa),
        .opb_i(kogge_opb),
        .cin_i(carry),
        .sum_o(kogge_sum)
    );

    always_comb begin : LT_OUTPUT
        lt_o = kogge_sum[-53];
    end

    always_comb begin : EQ_OUTPUT
        eq_o = ~|kogge_sum;
    end

    always_comb begin : SQRT_P1_M1_OUTPUT
        sqrtP1_M1_o = kogge_sum;
    end

endmodule