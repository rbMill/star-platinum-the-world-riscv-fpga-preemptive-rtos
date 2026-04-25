module sint_mul (
    input   logic [ 1:0] ctrl_i,
    input   logic [31:0] opa_i,
    input   logic [31:0] opb_i,
    output  logic [31:0] out_o
);
    
    logic [32:0] mul_a;
    logic [32:0] mul_b;
    logic [65:0] mul_sum;
    logic [65:0] mul_carry;
    logic [65:0] final_prod;

    always_comb begin : INPUT_PREPROCESSING
        if (ctrl_i == 2) begin
            mul_a = {opa_i[31], opa_i};
            mul_b = {1'b0     , opb_i};
        end
        else if (ctrl_i == 3) begin
            mul_a = {1'b0, opa_i};
            mul_b = {1'b0, opb_i};
        end
        else begin
            mul_a = {opa_i[31], opa_i};
            mul_b = {opb_i[31], opb_i};
        end
    end

    dadda33 mul (
        .opa_i  (mul_a),
        .opb_i  (mul_b),
        .sum_o  (mul_sum),
        .carry_o(mul_carry)
    );

    kogge #(66) final_adder (
        .opa_i(mul_sum),
        .opb_i(mul_carry),
        .cin_i(0),
        .sum_o(final_prod)
    );

    always_comb begin : OUTPUT
        if (ctrl_i == 0) begin
            out_o = final_prod[31: 0];
        end
        else begin
            out_o = final_prod[63:32];
        end
    end

endmodule
