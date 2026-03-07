module output_store (
    input   logic        clk,
    input   logic        rst_n,
    input   logic        ack_i,
    input   logic        valid_i,
    input   logic [63:0] result_i,
    input   logic [ 4:0] flags_i,
    output  logic [63:0] result_o,
    output  logic [ 4:0] flags_o,
    output  logic        valid_o,
    output  logic        ready_o
);

    logic valid_reg;
    always_ff @( posedge clk or negedge rst_n ) begin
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
    always_ff @( posedge clk or negedge rst_n ) begin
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
        if (valid_reg) begin
            result_o = result_reg;
            flags_o  = flags_reg;
            valid_o  = valid_reg;
        end
        else if (valid_i) begin
            result_o = result_i;
            flags_o  = flags_i;
            valid_o  = valid_i;
        end
        else begin
            result_o = 0;
            flags_o  = 0;
            valid_o  = 0;
        end
    end

    always_comb begin
        ready_o = !valid_reg;
    end

endmodule