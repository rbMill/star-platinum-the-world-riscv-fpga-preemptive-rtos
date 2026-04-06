module nonmul_comp #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic [ 1:                     -1] whichQuo_i,
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] rem_i,
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] den53_24_i,
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] den54_25_i,
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] den55_26_i,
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

    assign carry = whichQuo_i[1];

    kogge #(60) kogge (
        .opa_i(csa2_sum),
        .opb_i({csa2_carry, 1'b1}),
        .cin_i(carry),
        .sum_o(kogge_sum)
    );

    always_comb begin : LT_OUTPUT
        lt_o = kogge_sum[-53];
    end

    always_comb begin : EQ_OUTPUT
        eq_o = ~|kogge_sum;
    end

endmodule