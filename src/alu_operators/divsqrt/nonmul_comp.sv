module nonmul_comp #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] rem_i,
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] den54_25_i,
    input   logic [-53: -2*(MWIDTH+GRS_WIDTH)] den55_26_i,
    output  logic                              lt_o,                           
    output  logic                              eq_o                           
);  
    logic [-53: -2*(MWIDTH+GRS_WIDTH)] csa_sum;
    logic [-53: -2*(MWIDTH+GRS_WIDTH)] csa_carry;
    csa #(60) csa (
        .opa_i(rem_i),
        .opb_i(den54_25_i),
        .opc_i(den55_26_i),
        .sum_o(csa_sum),
        .carry_o(csa_carry)
    );


    logic [-53: -2*(MWIDTH+GRS_WIDTH)] kogge_sum;
    kogge #(60) kogge (
        .opa_i(csa_sum),
        .opb_i({csa_carry, 1'b1}),
        .cin_i(1),
        .sum_o(kogge_sum)
    );

    always_comb begin : LT_OUTPUT
        lt_o = kogge_sum[-53];
    end

    always_comb begin : EQ_OUTPUT
        eq_o = ~|kogge_sum;
    end

endmodule