
import typedefs::*;
module uni_addsub_with_reg (
    input   logic        clk,
    input   logic [63:0] op_a,
    input   logic [63:0] op_b,
    input   logic [ 2:0] ctrl,
    input   rm_t 	     rm,
    output  logic [63:0] out,
    output  logic uf,
    output  logic of,
    output  logic nx
);

    logic [63:0] op_a_reg;
    logic [63:0] op_b_reg;
    logic [ 2:0] ctrl_reg;
    rm_t         rm_reg;
    logic [63:0] out_net;
    logic        uf_net;
    logic        of_net;
    logic        nx_net;

    always_ff @( posedge clk ) begin : blockName
        op_a_reg    <= op_a;
        op_b_reg    <= op_b;
        ctrl_reg    <= ctrl;
        rm_reg      <= rm;
        out         <= out_net;
        uf          <= uf_net;
        of          <= of_net;
        nx          <= nx_net;
    end

    uni_addsub dut (.op_a(op_a_reg),
                    .op_b(op_b_reg),
                    .ctrl(ctrl_reg),
                    .rm(rm_reg),
                    .out(out_net),
                    .uf(uf_net),
                    .of(of_net),
                    .nx(nx_net));

endmodule