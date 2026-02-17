`ifdef VERILATOR
    `include "src/alu_operators/addsub.sv"
    `include "src/alu_operators/sep_addsub/fp_addsub.sv"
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
module sep_addsub #(
    parameter MWIDTH       = 52,                            // Double Precision Mantissa Width                         
    parameter EWIDTH       = 11,                           // Double Precision Exponent Width
    parameter GRSWIDTH     = 3,                             // Guard, Round, Sticky Bit
    parameter EFF_WIDTH    = MWIDTH + GRSWIDTH,             // Hidden Bit, Mantissa, Guard, Round Bits
    parameter FULL_WIDTH   = 2 + MWIDTH + GRSWIDTH         // Carry, Hidden Bit, Mantissa, GRS)
)(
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

    logic [31:0] int_addsub_o;
    addsub #(32) int_addsub (.opa_i(opa_i),
                             .opb_i(opb_i),
                             .mode_i(ctrl_i[0]),
                             .out(int_addsub_o));
    
    logic [63:0] fp_addsub_o;
    logic        uf, of, nx, nv;
    fp_addsub fp_addsub (.opa_i(opa_i),
                         .opb_i(opb_i),
                         .ctrl_i(ctrl_i),
                         .rm_i(rm_i),
                         .out(fp_addsub_o),
                         .uf_o(uf),
                         .of_o(of),
                         .nx_o(nx),
                         .nv_o(nv));

    always_comb begin
        if (ctrl_i[2]) begin
            out  = fp_addsub_o;
            uf_o = uf;
            of_o = of;
            nx_o = nx;
            nv_o = nv;
        end
        else begin
            out  = int_addsub_o;
            uf_o = 0;
            of_o = 0;
            nx_o = 0;
            nv_o = 0;
        end
    end

endmodule