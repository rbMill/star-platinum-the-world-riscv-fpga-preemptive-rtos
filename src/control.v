`ifndef CONTROL_DEFINED
`define CONTROL_DEFINED

module control_unit (
    input  [ 6: 0] op,
    input  [14:12] funct3,
    input          funct75,
    output         regwrite,
    output [ 1: 0] result_src,
    output         mem_write,
    output         jump,
    output         branch,
    output [ 2: 0] alu_ctrl,
    output         alu_src,
    output [ 1: 0] imm_src
);

    
    
endmodule
`endif