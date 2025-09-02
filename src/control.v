`ifndef CONTROL_DEFINED
`define CONTROL_DEFINED

module control_unit (
    input      [ 6: 0] op,
    input      [14:12] funct3,
    input      [ 6: 0] funct7,
    output reg [ 1: 0] u_type_sel,
    output reg         regwrite,
    output reg [ 1: 0] result_src,
    output reg         mem_write,
    output reg         jump,
    output reg         branch,
    output reg [ 3: 0] alu_ctrl,
    output reg         alu_src,
    output reg [ 1: 0] imm_src,
    output reg         jalr
);

    always @* begin
        
        if (op == 7'b0010011)
            u_type_sel <= 2'b01;
        else if (op == 7'b0110111)
            u_type_sel <= 2'b10;
        else
            u_type_sel <= 2'b00;

        if (op[1:0] == 2'b11 & ({op[6], op[4:3]} == 3'b010 | {op[6:5], op[3:2]} == 4'b0000 | {op[6:4], op[2]} == 4'b1101 | op[5:2] == 4'b1011))
            regwrite = 1'b1;
        else regwrite = 1'b0;

        // R-type, U-type, Immediate Instructions
        if ({op[6], op[4:3], op[1:0]} == 5'b01011)
            result_src <= 2'b00;
        // LOAD Instructions
        else if (op == 7'b0000011)
            result_src <= 2'b01;
        // J-type Instructions
        else if ({op[6:4], op[2:0]} == 6'b110111)
            result_src <= 2'b10;

        if (op == 7'b0100011)
            mem_write <= 1'b1;
        else mem_write <= 1'b0;


    end
    
endmodule
`endif