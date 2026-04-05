module coeff #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic                             isDouble_i,
    input   logic                             isInt_i,
    input   logic                             getP1_i,
    input   logic                             getM1_i,
    input   logic                             isDiv_i,
    input   logic [ 3 :                   0 ] state_i,
    input   logic [11 :                   0 ] approx_i,
    input   logic [ 0 : -(MWIDTH+GRS_WIDTH) ] den_reg_i,
    input   logic [ 0 : -(MWIDTH+GRS_WIDTH) ] quo_reg_i,
    output  logic [ 1 : -(MWIDTH+GRS_WIDTH) ] num_coeff_o,
    output  logic [ 1 : -(MWIDTH+GRS_WIDTH) ] den_coeff_o
);

    logic [ 0 : -(MWIDTH+GRS_WIDTH)] inc_opi;
    always_comb begin : INCREMENTER_INPUT
        if (getP1_i && isInt_i) begin
            inc_opi = quo_reg_i;   // +1 Int Quotient
        end
        else if (getP1_i) begin
            inc_opi = {quo_reg_i[0 : -24], ({29{~isDouble_i}} | quo_reg_i[-25 : -53]), 3'b111};   // +1 on the LSB of both Double and single Quotient
        end
        else begin
            inc_opi = ~den_reg_i[-1 : -(MWIDTH+GRS_WIDTH)];
        end
    end

    logic [ 0 : -(MWIDTH+GRS_WIDTH)] inc_out;
    inc #(1+MWIDTH+GRS_WIDTH) incrementer (
        .op_i(inc_opi),
        .out_o(inc_out)
    );

    logic [ 0 : -(MWIDTH)] dec_opi;
    always_comb begin : DECREMENTER_INPUT
        if (getM1_i && isInt_i) begin
            dec_opi = quo_reg_i;   // +1 Int Quotient
        end else begin
            dec_opi = {quo_reg_i[0 : -24], ({29{isDouble_i}} & quo_reg_i[-25 : -53])};   // -1 on the LSB of both Double and Single Quotient
        end
    end

    logic [ 0 : -(MWIDTH)] dec_out;
    dec #(1+MWIDTH) decrementer (
        .op_i(dec_opi),
        .out_o(dec_out)
    );

    always_comb begin : NUM_COEFF_OUTPUT
        if (state_i == 1) begin
            num_coeff_o = {approx_i, (MWIDTH+GRS_WIDTH-10)'(0)};
        end
        else if (getP1_i || getM1_i) begin
            num_coeff_o = quo_reg_i;
        end
        else if (den_reg_i[0] && ~|den_reg_i[-1:-(MWIDTH+GRS_WIDTH)]) begin     // For cases where Den = 
            num_coeff_o = den_reg_i;
        end
        else begin
            num_coeff_o = {~den_reg_i[0], inc_out[-1:-(MWIDTH+GRS_WIDTH)]};
        end
    end

    always_comb begin : DEN_COEFF_OUTPUT
        if (state_i == 1) begin
            den_coeff_o = {approx_i, (MWIDTH+GRS_WIDTH-10)'(0)};
        end
        else if (getP1_i) begin
            den_coeff_o = inc_out;
        end
        else if (getM1_i) begin
            den_coeff_o = {{dec_out[0 : -24], ({29{isDouble_i}} & dec_out[-25 : -53])}, 3'd0};      // Uses mask to make [-25:53] = 0 when single is the output
        end
        else if (den_reg_i[0] && ~|den_reg_i[-1:-(MWIDTH+GRS_WIDTH)]) begin
            den_coeff_o = den_reg_i;
        end
        else begin
            den_coeff_o = {~den_reg_i[0], inc_out[-1:-(MWIDTH+GRS_WIDTH)]};
        end
    end

endmodule