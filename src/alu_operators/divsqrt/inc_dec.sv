module inc_dec #(parameter DWIDTH = 57) (
    input   logic               ctrl_i,     // 0 - Increment ; 1 = Decrement
    input   logic [DWIDTH-1:0]  op_i,
    output  logic [DWIDTH-1:0]  out_o
);
    
    logic [DWIDTH-1:0] inc_o;
    inc #(DWIDTH) inc (
        .op_i(op_i),
        .out_o(inc_o)
    );

    logic [DWIDTH-1:0] dec_o;
    dec #(DWIDTH) dec (
        .op_i(op_i),
        .out_o(dec_o)
    );

    assign out_o = ctrl_i ? dec_o : inc_o;

endmodule
