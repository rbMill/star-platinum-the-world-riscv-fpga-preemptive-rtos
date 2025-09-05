`ifndef TOP_DEFINED
`define TOP_DEFINED


`include "src/pc.v"
`include "src/pipereg_if_id.v"
`include "src/extend.sv"
`include "src/regfile.v"
`include "src/mux.v"
`include "src/alu.v"
`include "src/control.v"

module risc #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    input               clk,
    input               rst_n,
    input  [DWIDTH-1:0] instr_mem,
    input  [DWIDTH-1:0] data_mem,
    output [AWIDTH-1:0] instr_addr,
    output [AWIDTH-1:0] data_addr
);

    wire [AWIDTH-1:0] if_pc;
    wire [AWIDTH-1:0] if_pc_next;
    wire [DWIDTH-1:0] if_inst;

    wire [AWIDTH-1:0] id_pc;
    wire [AWIDTH-1:0] id_pc_next;
    wire [DWIDTH-1:0] id_inst;

    wire if_stall_n;
    wire id_stall;
    wire id_flush;

    assign instr_addr = if_pc;

    pc #( .AWIDTH (AWIDTH) )
    pc_i (
        .clk        (clk),
        .ld_i       (),
        .cnt_en_n   (if_stall_n),
        .addr_i     (),
        .pc_o       (if_pc),
        .pc_next_o  (if_pc_next)
    );

    pipereg_if_id #(
        .AWIDTH (AWIDTH),
        .DWIDTH (DWIDTH)
    )
    reg_if_id (
        .clk            (clk),
        .rst_n          (rst_n),
        .stall_decode_n (id_stall),
        .flush_decode   (id_flush),
        .instr_fetch    (if_inst),
        .pc_fetch       (if_pc),
        .pc_next_fetch  (if_pc_next),
        .instr_decode   (id_inst),
        .pc_decode      (id_pc),
        .pc_next_decode (id_pc_next)
    );
    
endmodule
`endif