`ifndef ALU_DEFINED
`define ALU_DEFINED
`include "src/constants.vh"
`timescale 1ns/1ns


module alu # (parameter DWIDTH = 32) (
    input       [3:0]           alu_cntrl_i,
    input       [DWIDTH-1:0]    srcA_i,
    input       [DWIDTH-1:0]    srcB_i,
    output                      zero_o,
    output reg  [DWIDTH-1:0]    alu_out
);

    wire signed [DWIDTH-1:0] signedA;
    wire signed [DWIDTH-1:0] signedB;
    assign signedA = srcA_i;
    assign signedB = srcB_i;
    assign zero_o  = alu_out == 'b0;

    always @*
        case (alu_cntrl_i)
            `ALU_ADD     :   alu_out = srcA_i + srcB_i;
            `ALU_SUB     :   alu_out = srcA_i - srcB_i;
            `ALU_XOR     :   alu_out = srcA_i ^ srcB_i;
            `ALU_OR      :   alu_out = srcA_i | srcB_i;
            `ALU_AND     :   alu_out = srcA_i & srcB_i;
            `ALU_SLL     :   alu_out = srcA_i << srcB_i[4:0];
            `ALU_SRL     :   alu_out = srcA_i >> srcB_i[4:0];
            `ALU_SRA     :   alu_out = srcA_i >>> srcB_i[4:0];
            `ALU_SLT     :   alu_out = {31'b0, signedA < signedB};
            `ALU_SLTU    :   alu_out = {31'b0, srcA_i < srcB_i};
            default      :   alu_out = 'bX;
        endcase

endmodule

`endif