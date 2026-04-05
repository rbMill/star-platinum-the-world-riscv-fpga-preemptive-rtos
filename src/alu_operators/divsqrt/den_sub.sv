module den_sub #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic                             clk,
    input   logic                             rst_n,
    input   logic                             valid_i,
    input   logic                             isInt_i,
    input   logic                             int_sign_i,
    input   logic                             isDouble_i,
    input   logic                             store_den_i,
    input   logic [ 2:                     0] mode_i,
    input   logic [ 0:   -(MWIDTH+GRS_WIDTH)] norm_den_i, 
    input   logic [-1:                   -53] unnorm_den_i,
    output  logic [ 3: -2*(MWIDTH+GRS_WIDTH)] den54_25_o,
    output  logic [ 3: -2*(MWIDTH+GRS_WIDTH)] den55_26_o
);
    
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] int_den54_25;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] int_den55_26;

    always_ff @( posedge clk or negedge rst_n ) begin : INT_DEN54_25
        if (!rst_n) begin
            int_den54_25 <= 0; 
        end
        else if (!valid_i) begin
            int_den54_25 <= 0; 
        end
        else if (store_den_i && isInt_i) begin
            int_den54_25 <= 32'd1 ^ {32{!int_sign_i}};
        end
        else if (store_den_i && !isInt_i &&  isDouble_i) begin
            int_den54_25 <= ~({3'd0, norm_den_i, 56'd0} >> 54);
        end
        else if (store_den_i && !isInt_i && !isDouble_i) begin
            int_den54_25 <= ~({3'd0, norm_den_i, 56'd0} >> 25);
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin : INT_DEN55_26
        if (!rst_n) begin
            int_den55_26 <= 0; 
        end
        else if (!valid_i) begin
            int_den55_26 <= 0; 
        end
        else if (store_den_i && isInt_i) begin
            int_den55_26 <= unnorm_den_i ^ {32{int_sign_i}};
        end
        else if (store_den_i && !isInt_i &&  isDouble_i) begin
            int_den55_26 <= ~({3'd0, norm_den_i, 56'd0} >> 55);
        end
        else if (store_den_i && !isInt_i && !isDouble_i) begin
            int_den55_26 <= ~({3'd0, norm_den_i, 56'd0} >> 26);
        end
    end

    always_comb begin : OUTPUT_LOGIC
        den54_25_o = int_den54_25;
        den55_26_o = int_den55_26;
    end

endmodule