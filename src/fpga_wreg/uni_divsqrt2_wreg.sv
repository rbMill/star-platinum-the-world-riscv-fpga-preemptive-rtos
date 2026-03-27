import typedefs::*;
module uni_divsqrt2_wreg #(
    parameter MWIDTH    = 53, 
    parameter GRS_WIDTH = 18,
    parameter MAX_ITER  = 9
)(
    input   logic        clk,
    input   logic        rst_n,
    input   logic        valid_i,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    input   rm_t         rm_i,
    output  logic [63:0] out_o,
    output  logic [ 4:0] flags_o,
    output  logic        valid_o
);

    logic        valid_reg;
    logic [63:0] opa_reg;
    logic [63:0] opb_reg;
    logic [ 2:0] ctrl_reg;
    rm_t         rm_reg;
    logic [63:0] out_net;
    logic [ 4:0] flags_net;
    logic        valid_net;

    always_ff @( posedge clk ) begin
        valid_reg   <= valid_i;
        opa_reg     <= opa_i;
        opb_reg     <= opb_i;
        ctrl_reg    <= ctrl_i;
        rm_reg      <= rm_i;
        out_o       <= out_net;
        flags_o     <= flags_net;
        valid_o     <= valid_net;
    end

    uni_divsqrt div (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_reg),
        .opa_i(opa_reg),
        .opb_i(opb_reg),
        .ctrl_i(ctrl_reg),
        .rm_i(rm_reg),
        .out_o(out_net),
        .flags_o(flags_net),
        .valid_o(valid_net)
    );

endmodule