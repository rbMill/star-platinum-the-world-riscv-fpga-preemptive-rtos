module sfp_sqrt_ctrl #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3,
    parameter SQRT32_ITER = 2,
    parameter SQRT64_ITER = 3
) (
    input   logic                         clk,
    input   logic                         rst_n,
    input   logic                         valid_i,
    input   logic                         isDouble_i,
    input   logic                         isDiv_i,
    input   logic                         num_lt_i,
    input   logic                         num_eq_i,
    input   logic                         den_lt_i,
    input   logic [4:                  0] state_i,
    input   logic [4:                  0] corrector_state_i,
    input   logic [0:-(MWIDTH+GRS_WIDTH)] sqrt_i,
    input   logic [0:-(MWIDTH+GRS_WIDTH)] sqrtP1_M1_i,
    output  logic [0:-(MWIDTH+GRS_WIDTH)] sqrt_o,
    output  logic                         compute_coeff_o,
    output  logic                         output_coeff_o,
    output  logic                         sqrt_iter_done_o,
    output  logic                         get_sqrtP1_o,
    output  logic                         get_sqrtM1_o
);

    localparam SQRT32_END = 2*SQRT32_ITER + 1;
    localparam SQRT64_END = 2*SQRT64_ITER + 1;

    logic [0:-(MWIDTH+GRS_WIDTH)] sqrt0_reg;

    always_ff @( posedge clk ) begin : COMPUTE_COEFFICIENT_REG
        if (!rst_n || !valid_i) begin
            compute_coeff_o <= 0;
        end
        else begin 
            compute_coeff_o <=  (state_i >= 1) && 
                                ((state_i <= (SQRT32_END-2) && !isDouble_i) || (state_i <= (SQRT64_END-2) && isDouble_i)) && 
                                state_i[0] &&
                                !isDiv_i;
        end
    end

    always_ff @( posedge clk ) begin : OUTPUT_COEFFICIENT_REG
        if (!rst_n || !valid_i) begin
            output_coeff_o <= 0;
        end
        else begin 
            output_coeff_o <=  ((state_i <= (SQRT32_END-1) && !isDouble_i) || (state_i <= (SQRT64_END-1) && isDouble_i)) && 
                                !state_i[0] &&
                                !isDiv_i;
        end
    end

    always_comb begin : SQRT_ITERATION_DONE
        sqrt_iter_done_o = !isDiv_i && ((!isDouble_i && state_i == SQRT32_END) || (isDouble_i && state_i == SQRT64_END));
    end

    always_comb begin
        get_sqrtP1_o = corrector_state_i == 1 && !isDiv_i;
        get_sqrtM1_o = corrector_state_i == 2 && !isDiv_i;
    end

    logic den_lt_reg;
    always_ff @( posedge clk ) begin : DEN_LT_REG
        if (!rst_n || !valid_i) begin
            den_lt_reg <= 0;
        end
        else if (corrector_state_i < 3) begin
            den_lt_reg <= den_lt_i;
        end
    end

    logic [0:-(MWIDTH+GRS_WIDTH)] sqrtP1_M1_reg;
    always_ff @( posedge clk ) begin : SQRTP1_M1_REG
        if (!rst_n || !valid_i) begin
            sqrtP1_M1_reg <= 0;
        end
        else if (get_sqrtP1_o || get_sqrtM1_o) begin
            sqrtP1_M1_reg <= sqrtP1_M1_i;
        end
    end

    logic isCorrSqrtP1_M1;
    always_ff @( posedge clk ) begin : IS_CORRECTSQRT_P1_M1
        if (!rst_n || !valid_i) begin
            isCorrSqrtP1_M1 <= 0;
        end
        else if (get_sqrtP1_o || get_sqrtM1_o) begin
            isCorrSqrtP1_M1 <= !den_lt_i || get_sqrtM1_o;
        end
    end

    always_ff @( posedge clk ) begin : SQRT_REG
        if (!rst_n || !valid_i) begin
            sqrt0_reg <= 0;
        end
        else if (sqrt_iter_done_o) begin
            sqrt0_reg <= {sqrt_i[0:-24], sqrt_i[-25:-MWIDTH] & {29{isDouble_i}}, 3'd0};         // Correction State 1
            // sqrt0_reg <= {sqrt_i[0:-(MWIDTH)], 3'd0};
        end
        else if (isCorrSqrtP1_M1 && corrector_state_i == 3 ) begin
            sqrt0_reg[  0:-24] <= sqrtP1_M1_reg[0:-24];
            sqrt0_reg[    -25] <= (!isDouble_i && (!num_lt_i || num_eq_i)) || (isDouble_i & sqrtP1_M1_reg[-25]);
            sqrt0_reg[    -26] <= !isDouble_i || (isDouble_i & sqrtP1_M1_reg[-26]);
            sqrt0_reg[-27:-53] <= {27{isDouble_i}} & sqrtP1_M1_reg[-27:-53];
            sqrt0_reg[    -54] <= isDouble_i && (!num_lt_i || num_eq_i);
            sqrt0_reg[    -55] <= isDouble_i;
            sqrt0_reg[    -56] <= 0;

                // sqrt0_reg <= {sqrt0_reg[0:-(MWIDTH)], !num_lt_i || num_eq_i , 2'b10};
        end
        else if (!isCorrSqrtP1_M1 && corrector_state_i == 3 ) begin
            sqrt0_reg[  0:-24] <= sqrt0_reg[0:-24];
            sqrt0_reg[    -25] <= (!isDouble_i && (!num_lt_i || num_eq_i)) || (isDouble_i & sqrt0_reg[-25]);
            sqrt0_reg[    -26] <= !isDouble_i || (isDouble_i & sqrt0_reg[-26]);
            sqrt0_reg[-27:-53] <= {27{isDouble_i}} & sqrt0_reg[-27:-53];
            sqrt0_reg[    -54] <= isDouble_i && (!num_lt_i || num_eq_i);
            sqrt0_reg[    -55] <= isDouble_i;
            sqrt0_reg[    -56] <= 0;

                // sqrt0_reg <= {sqrt0_reg[0:-(MWIDTH)], !num_lt_i || num_eq_i , 2'b10};
        end
        else if ( corrector_state_i == 4 ) begin
            sqrt0_reg[  0:-25] <= sqrt0_reg[0:-25];
            sqrt0_reg[    -26] <= (!isDouble_i && (!num_lt_i || num_eq_i)) || (isDouble_i & sqrt0_reg[-26]);
            sqrt0_reg[    -27] <= (isDouble_i & sqrt0_reg[-27]);                  
            sqrt0_reg[-28:-54] <= {27{isDouble_i}} & sqrt0_reg[-28:-54];
            sqrt0_reg[    -55] <= isDouble_i && (!num_lt_i || num_eq_i);
            sqrt0_reg[    -56] <= 0;
    
            // sqrt0_reg <= {sqrt0_reg[0:-(MWIDTH+1)], !num_lt_i || num_eq_i , 1'b0};
        end
        else if ( corrector_state_i == 5) begin
            sqrt0_reg[  0:-26] <= sqrt0_reg[0:-26];
            sqrt0_reg[    -27] <= (!isDouble_i && !num_eq_i) || (isDouble_i & sqrt0_reg[-27]);
            sqrt0_reg[-28:-55] <= {28{isDouble_i}} & sqrt0_reg[-28:-55];
            sqrt0_reg[    -56] <= isDouble_i &&  !num_eq_i;

            // sqrt0_reg <= {sqrt0_reg[0:-(MWIDTH+2)], !num_eq_i};
        end
    end

    always_comb begin : SQRT_OUTPUT
        if (isCorrSqrtP1_M1 && corrector_state_i == 3) begin
            sqrt_o[  0:-24] = sqrtP1_M1_reg[0:-24];
            sqrt_o[    -25] = !isDouble_i || (isDouble_i & sqrtP1_M1_reg[-25]);
            sqrt_o[-26:-53] = {28{isDouble_i}} & sqrtP1_M1_reg[-26:-53];
            sqrt_o[    -54] = isDouble_i;
            sqrt_o[-55:-56] = 0;        
        end
        else if (!isCorrSqrtP1_M1 && corrector_state_i == 3) begin
            sqrt_o[  0:-24] = sqrt0_reg[0:-24];
            sqrt_o[    -25] = !isDouble_i || (isDouble_i & sqrt0_reg[-25]);
            sqrt_o[-26:-53] = {28{isDouble_i}} & sqrt0_reg[-26:-53];
            sqrt_o[    -54] = isDouble_i;
            sqrt_o[-55:-56] = 0;        
        end
        else begin
            sqrt_o = sqrt0_reg;
        end
    end

endmodule