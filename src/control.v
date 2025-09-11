`include "include/constants.vh"
`timescale 1ps/1ps

`ifndef CONTROL_DEFINED
`define CONTROL_DEFINED

module control_unit (
    input      [ 6: 0] op,
    input      [14:12] funct3,
    input      [ 6: 0] funct7,
    output reg         regwrite,
    output reg [ 1: 0] result_src,
    output reg         mem_write,
    output reg [ 2: 0] load_store,
    output reg [ 1: 0] jump,
    output reg [ 1: 0] branch,
    output reg         upper_imm,
    output reg [ 3: 0] alu_ctrl,
    output reg         alu_src,
    output reg [ 2: 0] imm_src
);

    always @* begin
        
        // To implement Flags for Memory Access

        // REGWRITE Decision
        regwrite = (op[5:2] != 4'b1000);

        // RESULT_SRC Decision
        if      (op[6:3] == 4'b0000)             result_src = 2'b01;
        else if ({op[6:4], op[2]} == 4'b1101)    result_src = 2'b10;
        else                                     result_src = 2'b00;

        // MEM_WRITE Decision
        if (op[6:3] == 4'b0100) mem_write = 1'b1;
        else                    mem_write = 1'b0;

        // Load-Store Type
        if ({op[6], op[4:2]} == 4'b0000) begin
            load_store[2] = (funct3 == 3'd5) ? 1'b1 : op[5];
            load_store[1:0] = (funct3 < 3'd3) ? funct3[13:12] : 2'b11; 

            //////////////////////////////////////////////////////////////////////     
            //                             DERIVATION                          ///
            //////////////////////////////////////////////////////////////////////        
            //        case          funct3                                      //
            //      0 - 000 - lb     000 /                                      //
            //      1 - 001 - lh     001 / -> load_store[1:0] = funct3[1:0]     //
            //      2 - 010 - lw     010 /                                      //
            //      3 - 011 - lbu    100      load_store[1:0] = 2'b11           //
            //      4 - 100 - sb     000 /                                      //
            //      5 - 101 - sh     001 / -> load_store[1:0] = funct3[1:0]     //
            //      6 - 110 - sw     010 /                                      //
            //      7 - 111 - lhu    101      load_store[1:0] = 2'b11           //
            //////////////////////////////////////////////////////////////////////
        
            alu_ctrl = `ALU_ADD;
        
        end
        else load_store = 3'b010;

        // JUMP Decision
        if ({op[6:4], op[2]} == 4'b1101) begin
            jump[1] = 1'b1;
            jump[0] = !op[3];
            imm_src = {1'b0, {2{op[3]}}};
            alu_ctrl = 4'b0000;
        end
        else jump = 2'b00;

        // BRANCH Decision
        if (op[6:2] == 5'b11000) begin
            branch[1] = 1'b1;
            branch[0] = funct3[12];
            imm_src = 3'b010;
            case (funct3[14:13])
                2'b00:  alu_ctrl = `ALU_SUB;
                2'b10:  alu_ctrl = `ALU_SLT;
                2'b11:  alu_ctrl = `ALU_SLTU;
                default: alu_ctrl = `ALU_SUB;
            endcase
        end
        else branch = 2'b00;

        // UPPER_IMM Decision
        if ({op[6], op[4:2]} == 4'b0101) begin
            upper_imm = 1'b1;
            alu_ctrl = op[5] ? `ALU_LUI : 4'b0000;
            imm_src = 3'b100;
        end
        else upper_imm = 1'b0;

        // ALU_CTRL Decision
        if ({op[6], op[4:2]} == 4'b0100) begin
            case (funct3)
                3'd0:   alu_ctrl = funct7[5] ? `ALU_SUB : `ALU_ADD; 
                3'd1:   alu_ctrl = `ALU_SLL;
                3'd2:   alu_ctrl = `ALU_SLT;
                3'd3:   alu_ctrl = `ALU_SLTU;
                3'd4:   alu_ctrl = `ALU_XOR;
                3'd5:   alu_ctrl = funct7[5] ? `ALU_SRA : `ALU_SRL;
                3'd6:   alu_ctrl = `ALU_OR;
                3'd7:   alu_ctrl = `ALU_AND; 
            endcase
        end

        // ALU_SRC Decision
        // With Register + Immediate
        if (({op[6:4],op[2]} == 4'b0010) || ({op[6:4],op[2]} == 4'b0000) || ({op[6:4],op[2]} == 4'b0100) || ({op[6:4],op[2]} == 4'b0011))
            alu_src = 1'b1;
        else
            alu_src = 1'b0;

        // IMM_SRC Decision
        if      ({op[6:5], op[3:2]} == 4'b0000) imm_src = 3'b000;
        else if (op[6:3] == 4'b0100) imm_src = 3'b001;
        else if (op[5:2] == 4'b1100) imm_src = 3'b000;

    end
    
endmodule
`endif