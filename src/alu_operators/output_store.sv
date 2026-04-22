module output_store (
    input   logic        clk,
    input   logic        rst_n,
    input   logic        ack_i,
    input   logic        valid_i,
    input   logic        isOutputSingle_i,
    input   logic        isMovIntToS_i,
    input   logic [63:0] result_i,
    input   logic [ 4:0] flags_i,
    output  logic [63:0] result_o,
    output  logic [ 4:0] flags_o,
    output  logic        valid_o
);

    logic valid_reg;
    always_ff @( posedge clk ) begin
        if (!rst_n) begin
            valid_reg <= 0;
        end
        else if (ack_i) begin
            valid_reg <= 0;
        end
        else if (valid_i) begin
            valid_reg <= 1;
        end
    end

    logic [63:0] result_reg;
    logic [ 4:0] flags_reg;
    always_ff @( posedge clk ) begin
        if (!rst_n) begin
            result_reg  <= 0;
            flags_reg   <= 0;
        end
        else if (~valid_reg && valid_i) begin
            result_reg  <= result_i;
            flags_reg   <= flags_i;
        end
    end

    always_comb begin
        if (valid_reg && isOutputSingle_i) begin
            result_o = {{32{1'b1}}, result_reg[63], result_reg[59:52], result_reg[51 -: 23]};
        end
        else if (valid_reg && isMovIntToS_i) begin
            result_o = {{32{1'b1}}, result_reg[31:0]};
        end
        else if (valid_reg && ~isOutputSingle_i) begin
            result_o = result_reg;
        end
        else begin
            result_o = 0;
        end
    end

    always_comb begin
        if (valid_reg) begin
            flags_o  = flags_reg;
        end
        else begin
            flags_o  = 0;
        end
    end

    always_comb begin
        valid_o = valid_reg;
    end

endmodule