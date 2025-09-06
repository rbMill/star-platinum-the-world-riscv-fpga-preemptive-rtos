`ifndef CONTROL_DEFINED
`define CONTROL_DEFINED

module control_unit (
    input      [ 6: 0] op,
    input      [14:12] funct3,
    input      [ 6: 0] funct7,
    output reg         regwrite,
    output reg [ 1: 0] result_src,
    output reg         mem_write,
    output reg [ 1: 0] jump,
    output reg         branch,
    output reg         upper_imm,
    output reg [ 3: 0] alu_ctrl,
    output reg         alu_src,
    output reg [ 2: 0] imm_src
);

    always @* begin
        
        // REGWRITE Decision
        regwrite = (op[5:2] != 4'b1000);

        // RESULT_SRC Decision
        if (op[6:3] == 4'b0000)                  result_src = 2'b01;
        else if ({op[6:4], op[2]} == 4'b1101)    result_src = 2'b10;
        else                                     result_src = 2'b00;

        // MEM_WRITE Decision
        if (op[6:3] == 4'b0100) mem_write = 1'b1;
        else                    mem_write = 1'b0;

        // JUMP Decision
        if ({op[6:4], op[2]} == 4'b1101) begin
            jump[1] = 1'b1;
            jump[0] = !op[3];
        end
        else jump = 2'b00;

        // BRANCH Decision
        branch = op[6:2] == 5'b11000;

        // UPPER_IMM Decision
        if ({op[6], op[4:2]} == 4'b0101) upper_imm = 1'b1;
        else                             upper_imm = 1'b0;

        // ALU_SRC Decision
        // With Register + Immediate
        if (({op[6:4],op[2]} == 4'b0010) || ({op[6:4],op[2]} == 4'b0000) || ({op[6:4],op[2]} == 4'b0100) || ({op[6:4],op[2]} == 4'b0011))
            alu_src <= 1'b1;
        else
            alu_src <= 1'b0;

    end
    
endmodule
`endif