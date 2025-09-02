`ifndef CONTROL_DEFINED
`define CONTROL_DEFINED

module control_unit (
    input  [ 6: 0] op,
    input  [14:12] funct3,
    input  [ 6: 0] funct7,
    output         regwrite,
    output [ 1: 0] result_src,
    output         mem_write,
    output         jump,
    output         branch,
    output [ 2: 0] alu_ctrl,
    output         alu_src,
    output [ 1: 0] imm_src
);
        
    assign regwrite   = op[1:0] == 2'b11 & ({op[6], op[4:3]} == 3'b010 | {op[6:5], op[3:2]} == 4'b0000 | {op[6:4], op[2]} == 4'b1101 | op[5:2] == 4'b1011);

    
endmodule
`endif