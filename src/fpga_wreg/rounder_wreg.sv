`ifdef VERILATOR
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/b_shift.sv"
    `include "include/typedefs.sv"
`endif 

`timescale 1ns/100ps

import typedefs::*;
module rounder_wreg #(
    parameter MWIDTH       = 52,                    // Double Precision Mantissa Width                         
    parameter SM_WIDTH     = 23,                    // Single Precision Mantissa Width                 
    parameter EWIDTH       = 11,                    // Double Precision Exponent Width
    parameter GRSWIDTH     = 3                     // Guard, Round, Sticky Bit
) (
    input   logic                clk,
    input   logic                sign,              // 0 - Positive     1 - Negative
    input   logic                isDouble,          // 0 - Single       1 - Double
    input   rm_t                 rm,
    input   logic [GRSWIDTH-1:0] grs_i,
    input   logic [  MWIDTH-1:0] unrounded,
    input   logic [  EWIDTH-1:0] old_exp,
    output  logic [        63:0] fp_o,
    output  logic                of,
    output  logic                uf,
    output  logic                nx
);
    
    logic                sign_reg;         
    logic                isDouble_reg;     
    rm_t                 rm_reg;
    logic [GRSWIDTH-1:0] grs_i_reg;
    logic [  MWIDTH-1:0] unrounded_reg;
    logic [  EWIDTH-1:0] old_exp_reg;
    logic [        63:0] fp_o_net;
    logic                of_net;
    logic                uf_net;
    logic                nx_net;

    always_ff @( posedge clk ) begin
        sign_reg        <= sign;
        isDouble_reg    <= isDouble;
        rm_reg          <= rm;
        grs_i_reg       <= grs_i;
        unrounded_reg   <= unrounded;
        old_exp_reg     <= old_exp;
        fp_o            <= fp_o_net;
        of              <= of_net;
        uf              <= uf_net;
        nx              <= nx_net;
    end

    rounder round (
        .sign(sign_reg),
        .isDouble(isDouble_reg),
        .rm(rm_reg),
        .grs_i(grs_i_reg),
        .unrounded(unrounded_reg),
        .old_exp(old_exp_reg),
        .fp_o(fp_o_net),
        .of(of_net),
        .uf(uf_net),
        .nx(nx_net)
    );

endmodule