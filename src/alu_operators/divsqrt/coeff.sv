module coeff #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic                             clk,
    input   logic                             rst_n,
    input   logic                             valid_i,
    // input   logic                             isDiv_i,          // Will possibly be used!
    input   logic                             compute_coeff_i,
    input   logic                             output_coeff_i,   // Outputs Coeff During Square Root Iteration
    input   logic [ 2 :                   0 ] mode_i,          
    input   logic [ 3 :                   0 ] state_i,          
    input   logic [11 :                   0 ] approx_i,
    input   logic [ 0 : -(MWIDTH+GRS_WIDTH) ] den_i,
    input   logic [ 0 : -(MWIDTH+GRS_WIDTH) ] den_prod_i,
    input   logic [ 0 : -(MWIDTH+GRS_WIDTH) ] num_reg_i,
    input   logic [ 0 : -(MWIDTH+GRS_WIDTH) ] den_reg_i,
    output  logic [ 1 : -(MWIDTH+GRS_WIDTH) ] num_coeff_o,
    output  logic [ 1 : -(MWIDTH+GRS_WIDTH) ] den_coeff_o
);

    logic [-1 : -(MWIDTH+GRS_WIDTH)] onescomp_den;
    logic [ 0 : -(MWIDTH+GRS_WIDTH)] sqrt_coeff_reg;
    
    always_ff @( posedge clk ) begin : SQRT_COEFFICIENT_REGISTER
        if (!rst_n || !valid_i) begin
            sqrt_coeff_reg <= 0;
        end
        else if (compute_coeff_i) begin
            sqrt_coeff_reg <= den_prod_i;                        
        end
    end

    always_comb begin : ONES_COMPLENTER_DENREG
        onescomp_den = ~den_reg_i[-1 : -(MWIDTH+GRS_WIDTH)];
    end

    always_comb begin : NUMERATOR_COEFF_OUTPUT
        if (state_i == 1) begin
            num_coeff_o = {approx_i, (MWIDTH+GRS_WIDTH-10)'(0)};
        end
        else if (output_coeff_i) begin              // For Sqrt
            num_coeff_o = sqrt_coeff_reg;
        end
        else if (mode_i == 2) begin
            num_coeff_o = den_i;
        end
        else begin
            num_coeff_o = {1'b0,  (~den_reg_i[0]), onescomp_den};
        end
    end   

    always_comb begin : DENOMINATOR_COEFF_OUTPUTs
        if (state_i == 1) begin
            den_coeff_o = {approx_i, (MWIDTH+GRS_WIDTH-10)'(0)};
        end
        else if (compute_coeff_i) begin              // For Sqrt
            den_coeff_o = num_reg_i;
        end
        else if (output_coeff_i) begin               // For Sqrt
            den_coeff_o = sqrt_coeff_reg;
        end
        else if (mode_i == 2) begin
            den_coeff_o = den_i;
        end
        else begin
            den_coeff_o = {1'b0, (~den_reg_i[0]), onescomp_den};
        end
    end            

endmodule