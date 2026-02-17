`ifdef VERILATOR
    `include "src/alu_operators/addsub_pipe/addsub_valid_op.sv"
    `include "src/alu_operators/addsub_pipe/addsub_rounder.sv"
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/aligner.sv"
    `include "src/alu_operators/magcomp.sv"
    `include "src/alu_operators/normalizer.sv"
    `include "src/alu_operators/combuni_addsub.sv"
    `include "src/alu_operators/fp_addsub_sign.sv"
    `include "include/param.sv"
    `include "include/typedefs.sv"
`endif

/*
    A: Align
    F: Format & AddSub
    N: Normalize & Sign Logic
    R: Round & Selector
*/

import typedefs::*;
module pipeuni_addsub_wreg #(
    parameter MWIDTH       = 52,                            // Double Precision Mantissa Width                         
    parameter EWIDTH       = 11,                           // Double Precision Exponent Width
    parameter GRSWIDTH     = 3,                             // Guard, Round, Sticky Bit
    parameter EFF_WIDTH    = MWIDTH + GRSWIDTH,             // Hidden Bit, Mantissa, Guard, Round Bits
    parameter FULL_WIDTH   = 2 + MWIDTH + GRSWIDTH         // Carry, Hidden Bit, Mantissa, GRS)
)(
    input   logic        clk,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    input   rm_t 	     rm_i,
    output  logic [63:0] out,
    output  logic        uf_o,
    output  logic        of_o,
    output  logic        nx_o,
    output  logic        nv_o
);

    logic [63:0] opa_ireg;
    logic [63:0] opb_ireg;
    logic [ 2:0] ctrl_ireg;
    rm_t 	     rm_ireg;

    always_ff @( posedge clk ) begin
        opa_ireg  <= opa_i;
        opb_ireg  <= opb_i;
        ctrl_ireg <= ctrl_i;
        rm_ireg   <= rm_i;
    end

    logic [63:0] out_net;
    logic        uf_net;
    logic        of_net;
    logic        nx_net;
    logic        nv_net;
    pipeuni_addsub dut (.clk(clk),
                        .opa_i(opa_ireg),
                        .opb_i(opb_ireg),
                        .ctrl_i(ctrl_ireg),
                        .rm_i(rm_ireg),
                        .out(out_net),
                        .uf_o(uf_net),
                        .of_o(of_net),
                        .nx_o(nx_net),
                        .nv_o(nv_net));

    always_ff @( posedge clk ) begin
        out  <= out_net;
        uf_o <= uf_net;
        of_o <= of_net;
        nx_o <= nx_net;
        nv_o <= nv_net;
    end

endmodule