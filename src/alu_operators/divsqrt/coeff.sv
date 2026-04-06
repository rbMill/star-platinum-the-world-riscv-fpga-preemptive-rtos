module coeff #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic                             isDiv_i,          // Will possibly be used!
    input   logic [ 2 :                   0 ] mode_i,          
    input   logic [ 3 :                   0 ] state_i,          
    input   logic [11 :                   0 ] approx_i,
    input   logic [ 0 : -(MWIDTH+GRS_WIDTH) ] den_i,
    input   logic [ 0 : -(MWIDTH+GRS_WIDTH) ] den_reg_i,
    output  logic [ 1 : -(MWIDTH+GRS_WIDTH) ] num_coeff_o,
    output  logic [ 1 : -(MWIDTH+GRS_WIDTH) ] den_coeff_o
);

    logic [-1 : -(MWIDTH+GRS_WIDTH)] onescomp_den;
    always_comb begin : ONES_COMPLENTER_DENREG
        onescomp_den = ~den_reg_i[-1 : -(MWIDTH+GRS_WIDTH)];
    end

    always_comb begin : NUMERATOR_COEFF_OUTPUT
        if (state_i == 1) begin
            num_coeff_o = {approx_i, (MWIDTH+GRS_WIDTH-10)'(0)};
        end
        else if (mode_i == 2) begin
            num_coeff_o = den_i;
        end
        else begin
            num_coeff_o = {1'b0,  (~den_reg_i[0]), onescomp_den};
        end
    end   

    always_comb begin : DENOMINATOR_COEFF_OUTPUT
        if (state_i == 1) begin
            den_coeff_o = {approx_i, (MWIDTH+GRS_WIDTH-10)'(0)};
        end
        else if (mode_i == 2) begin
            den_coeff_o = den_i;
        end
        else begin
            den_coeff_o = {1'b0, (~den_reg_i[0]), onescomp_den};
        end
    end            

endmodule