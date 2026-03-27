module conv_wreg (
    input   logic        clk,
    input   logic [63:0] op_a_i,
    input   logic [ 4:0] ctrl_i,
    input   logic [ 2:0] rm_i,
    output  logic [63:0] out,
    output  logic [ 3:0] status_flags_o // {NV, OF, UF, NX}
);

    logic [63:0] op_a_reg;
    logic [ 4:0] ctrl_reg;
    logic [ 2:0] rm_reg;
    logic [63:0] out_net;
    logic [ 3:0] status_flags_net;

    always_ff @( posedge clk ) begin
        op_a_reg        <= op_a_i;
        ctrl_reg        <= ctrl_i;
        rm_reg          <= rm_i;
        out             <= out_net;
        status_flags_o  <= status_flags_net;
    end

   conv conv (  .op_a_i(op_a_reg),
                .ctrl_i(ctrl_reg),
                .rm_i(rm_reg),
                .out(out_net),
                .status_flags_o(status_flags_net));

endmodule