module compensator #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic                             clk,
    input   logic                             rst_n,
    input   logic                             valid_i,
    input   logic                             isInt_i,          
    input   logic                             isDouble_i,
    input   logic                             store_den_i,
    input   logic                             iter_done_i,
    input   logic                             denorm_done_i,
    input   logic [ 1:                    -1] whichQuo_i,
    input   logic [ 2:                     0] mode_i,
    input   logic [ 0:   -(MWIDTH+GRS_WIDTH)] num_i, 
    input   logic [ 0:   -(MWIDTH+GRS_WIDTH)] den_i,  
    output  logic [ 3: -2*(MWIDTH+GRS_WIDTH)] nummul53_24_o,
    output  logic [ 3: -2*(MWIDTH+GRS_WIDTH)] nummul54_25_o,
    output  logic [ 3: -2*(MWIDTH+GRS_WIDTH)] denmul53_24_o,
    output  logic [ 3: -2*(MWIDTH+GRS_WIDTH)] denmul55_26_o
);
    
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] int_den53_24;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] int_den54_25;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] int_den55_26;

    always_ff @( posedge clk or negedge rst_n ) begin : INT_DEN53_24
        if (!rst_n) begin
            int_den53_24 <= 0; 
        end
        else if (!valid_i) begin
            int_den53_24 <= 0; 
        end
        else if (iter_done_i &&  isDouble_i) begin
            int_den53_24 <= {3'd0, den_i, 56'd0} >> 53;
        end
        else if (iter_done_i && !isDouble_i) begin
            int_den53_24 <= {3'd0, den_i, 56'd0} >> 24;
        end
        else if (denorm_done_i) begin
            int_den53_24 <= num_i;
        end
        else if (store_den_i) begin
            int_den53_24 <= {3'd0, den_i, 56'd0} >> 56;
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin : INT_DEN54_25
        if (!rst_n) begin
            int_den54_25 <= 0; 
        end
        else if (!valid_i) begin
            int_den54_25 <= 0; 
        end
        else if (store_den_i &&  isDouble_i) begin
            int_den54_25 <= {3'd0, den_i, 56'd0} >> 54;
        end
        else if (store_den_i && !isDouble_i) begin
            int_den54_25 <= {3'd0, den_i, 56'd0} >> 25;
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin : INT_DEN55_26
        if (!rst_n) begin
            int_den55_26 <= 0; 
        end
        else if (!valid_i) begin
            int_den55_26 <= 0; 
        end
        else if (denorm_done_i) begin
            int_den55_26 <= den_i;
        end
        else if (store_den_i &&  isDouble_i) begin
            int_den55_26 <= {3'd0, den_i, 56'd0} >> 55;
        end
        else if (store_den_i && !isDouble_i) begin
            int_den55_26 <= {3'd0, den_i, 56'd0} >> 26;
        end
    end

    always_comb begin : NUMMUL_53_24_OUTPUT
        if ((mode_i == 3 && whichQuo_i[0])) begin
            nummul53_24_o = 0;
        end
        else if (mode_i == 2 && !isInt_i) begin
            nummul53_24_o = {3'd0, num_i, 56'd0};
        end
        else begin
            nummul53_24_o = int_den53_24 ^ { 4+2*(MWIDTH+GRS_WIDTH) {mode_i == 3 && whichQuo_i[1]}};
        end
    end

    always_comb begin : NUMMUL_54_25_OUTPUT
        if ( mode_i == 3 ) begin
            nummul54_25_o = ~int_den54_25;
        end
        else begin
            nummul54_25_o = 0;
        end
    end
    
    logic complement_denmul53_24;
    assign complement_denmul53_24 = (mode_i == 3 && whichQuo_i[1]) || (mode_i == 2 && !isInt_i);

    always_comb begin : DENMUL_53_24_OUTPUT
        if (( mode_i == 3 && whichQuo_i[0] )) begin
            denmul53_24_o = 0;
        end
        else begin
            denmul53_24_o = int_den53_24 ^ { 4+2*(MWIDTH+GRS_WIDTH) { complement_denmul53_24 }};
        end
    end

    always_comb begin : DENMUL_55_26_OUTPUT
        if ( mode_i == 3 || (mode_i == 2 && isInt_i)) begin
            denmul55_26_o = ~int_den55_26;
        end
        else if (mode_i == 2 && !isInt_i) begin
            denmul55_26_o = {3'd0, num_i, 56'd0};
        end
        else begin
            denmul55_26_o = 0;
        end
    end

endmodule