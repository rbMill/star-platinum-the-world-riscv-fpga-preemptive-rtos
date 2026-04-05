module inc_dec_wreg #(parameter DWIDTH = 57) (
    input   logic               clk,
    input   logic               ctrl_i,     // 0 - Increment ; 1 = Decrement
    input   logic [DWIDTH-1:0]  op_i,
    output  logic [DWIDTH-1:0]  out_o
);
    logic               ctrl_reg;
    logic [DWIDTH-1:0]  op_reg;
    logic [DWIDTH-1:0]  out_net;
    always_ff @( posedge clk ) begin
        op_reg   <= op_i;
        ctrl_reg <= ctrl_i;
        out_o    <= out_net;
    end

    inc_dec #(DWIDTH) inc_dec (
        .op_i(op_reg),
        .ctrl_i(ctrl_reg),
        .out_o(out_net)
    );

endmodule
