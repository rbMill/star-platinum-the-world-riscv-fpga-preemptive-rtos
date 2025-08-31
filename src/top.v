`ifndef TOP_DEFINED
`define TOP_DEFINED

`include "src/pc.v"
`include "src/alu.v"
`include "src/regfile.v"

module top #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    input clk,
    input rst,
    input inst_mem
);

reg  [DWIDTH-1:0] inst;
wire [DWIDTH-1:0] dbus1;
wire [DWIDTH-1:0] dbus2;
wire [DWIDTH-1:0] alu_out;

pc pc1 (
    .clk (clk),
    .rst (rst),
    .cnt_en (),
    .ld (),
    .addr_in (),
    .addr_out ()
);

regfile rf1 (
    .clk (clk),
    .rst (rst),
    .wr (),
    .data1_en (),
    .data2_en (),
    .data1_ptr (),
    .data2_ptr (),
    .wr_ptr (),
    .data_in (),
    .data1 (dbus1),
    .data2 (dbus2)
);

alu u1 (
    .in_a (dbus1),
    .in_b (dbus2),
    .opcode (),
    .funct3 (),
    .funct7 (),
    .out (alu_out)
);
    
endmodule
`endif