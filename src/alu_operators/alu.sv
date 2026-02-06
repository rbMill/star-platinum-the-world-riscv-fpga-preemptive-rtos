
`ifdef VERILATOR
    `include "src/alu_operators/int_comp.sv"
`endif

module alu (
    input   logic        clk_i,
    input   logic        en_i,
    input   logic        rst_n,
    input   logic        ack_i,
    input   logic [63:0] opa_i,
    input   logic [63:0] opb_i,
    input   logic [63:0] opc_i,
    input   logic [ 2:0] opgroup_i,
    input   logic [ 3:0] ctrl_i,
    input   logic [ 2:0] rm_i,
    output  logic [63:0] out_o,
    output  logic [ 4:0] flags_o,
    output  logic        valid_o
);
    
    int_comp icomp (.op_a(opa_i),
                    .op_b(opb_i),
                    .ctrl(ctrl_i),
                    .out(out_o));

endmodule