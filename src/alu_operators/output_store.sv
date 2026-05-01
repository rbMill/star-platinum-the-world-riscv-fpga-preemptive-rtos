module output_store (
    input   logic        valid_i,
    input   logic        isOutputSingle_i,
    input   logic        isMovIntToS_i,
    input   logic [63:0] result_i,
    input   logic [ 4:0] flags_i,
    output  logic [63:0] result_o,
    output  logic [ 4:0] flags_o,
    output  logic        valid_o
);

    always_comb begin
        if (valid_i && isOutputSingle_i) begin
            result_o = {{32{1'b1}}, result_i[63], result_i[59:52], result_i[51 -: 23]};
        end
        else if (valid_i && isMovIntToS_i) begin
            result_o = {{32{1'b1}}, result_i[31:0]};
        end
        else if (valid_i && ~isOutputSingle_i) begin
            result_o = result_i;
        end
        else begin
            result_o = 0;
        end
    end

    always_comb begin
        if (valid_i) begin
            flags_o  = flags_i;
        end
        else begin
            flags_o  = 0;
        end
    end

    always_comb begin
        valid_o = valid_i;
    end

endmodule