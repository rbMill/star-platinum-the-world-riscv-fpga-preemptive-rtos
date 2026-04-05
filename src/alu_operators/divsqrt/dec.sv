module dec #(parameter DWIDTH = 32) (
    input   logic [DWIDTH-1:0]  op_i,
    output  logic [DWIDTH-1:0]  out_o
);
    
    kogge #(DWIDTH) adder (
        .opa_i(op_i),
        .opb_i({DWIDTH{1'b1}}),
        .cin_i(0),
        .sum_o(out_o)
    );

endmodule