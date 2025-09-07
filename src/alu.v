`ifndef ALU_DEFINED
`define ALU_DEFINED
`include "include/constants.vh"



module alu #(
    parameter DWIDTH = 32
) (
    input                       branch_n_i,
    input       [3:0]           alu_ctrl_i,
    input       [DWIDTH-1:0]    srcA_i,
    input       [DWIDTH-1:0]    srcB_i,
    output                      zero_o,
    output reg  [DWIDTH-1:0]    alu_out
);

    wire signed [DWIDTH-1:0] signedA;
    wire signed [DWIDTH-1:0] signedB;
    assign signedA = srcA_i;
    assign signedB = srcB_i;
    assign zero_o  = (alu_out == 'b0) ^ branch_n_i;

    /////////////////////////////////////////////////////
    //              CONDITIONS TO CONSIDER             //
    // 1. XOR for Branching                            //
    // 2. 0 + imm << 12                                //
    /////////////////////////////////////////////////////
    always @*
        case (alu_ctrl_i)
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
            `ALU_LUI     :   alu_out = srcB_i;

            default      :   alu_out = 'bX;
        endcase

endmodule

`endif