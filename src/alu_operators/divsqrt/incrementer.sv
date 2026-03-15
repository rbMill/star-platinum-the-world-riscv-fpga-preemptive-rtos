module incrementer #(
    parameter DWIDTH = 60,
    parameter ADIST = 36
) (
    input   logic               incrementA_i,
    input   logic               incrementB_i,
    input   logic [DWIDTH-1:0]  op_i,
    output  logic [DWIDTH-1:0]  out
);

    kogge #(DWIDTH) increment ( .opa_i(op_i),
                                .opb_i({(DWIDTH-(ADIST-1))'(0), incrementA_i, (DWIDTH-ADIST-1)'(0), incrementB_i}),
                                .cin_i(0),
                                .sum_o(out));
endmodule