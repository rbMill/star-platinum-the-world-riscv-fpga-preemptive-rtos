module mod_mul (
    input   logic         int_sign_i,
    input   logic [ 52:0] opa_i,
    input   logic [ 52:0] opb_i,
    output  logic [105:0] prod_o
);

    logic [105 : 0] sum;
    logic [105 : 0] carry;
    logic [105 : 0] onescomp_sum;
    logic [105 : 0] onescomp_carry;
    logic [105 : 0] csa_sum;
    logic [105 : 0] csa_carry;

    dadda dadda53 (
        .x(opa_i),
        .y(opb_i),
        .z0(sum),
        .z1(carry)
    );

    always_comb begin : ONES_COMPLEMENTER
        onescomp_sum    = {106{int_sign_i}} ^ sum;
        onescomp_carry  = {106{int_sign_i}} ^ carry;
    end

    csa #(106) csa (
        .opa_i(onescomp_sum),
        .opb_i(onescomp_carry),
        .opc_i({104'd0, int_sign_i, 1'b0}),
        .sum_o(csa_sum),
        .carry_o(csa_carry)
    );

    kogge #(106) kogge (
        .opa_i(csa_sum),
        .opb_i(csa_carry << 1),
        .cin_i(0),
        .sum_o(prod_o)
    );

endmodule