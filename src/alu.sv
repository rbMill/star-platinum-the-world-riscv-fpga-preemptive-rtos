`ifndef ALU_DEFINED
`define ALU_DEFINED
`timescale 1ns/1ns

module alu #(
    parameter WIDTH = 32
) (
    input         [6:0]       opcode,
    input         [2:0]       funct3,
    input         [6:0]       funct7,
    input         [WIDTH-1:0] in_a,
    input         [WIDTH-1:0] in_b,
    output reg    [WIDTH-1:0] out
);

    always_comb begin
        case (funct3)
            3'b000 : case (funct7)
                7'b0000000 : out = in_a + in_b;
                // 7'b0000001 : out = in_a * in_b;
                7'b0100000 : out = in_a - in_b;
                default: out = 'b0;
            endcase

            3'b001 : case (funct7)
                7'b0000000 : out = in_a << in_b;
                // 7'b0000001 : out = in_a * in_b >> 32;
                default: out = 'b0;
            endcase

            3'b010 : case (funct7)
                7'b0000000 : out = in_a < in_b ? 'b1 : {WIDTH{1'b0}};
                // 7'b0000001 : out = in_a * in_b >> 32;
                default: out = 'b0;
            endcase

            3'b011 : case (funct7)
                7'b0000000 : out = in_a < in_b ? 'b1 : {WIDTH{1'b0}};
                // 7'b0000001 : out = in_a * in_b >> 32;
                default: out = 'b0;
            endcase

            3'b100 : case (funct7)
                7'b0000000 : out = in_a ^ in_b;
                // 7'b0000001 : out = in_a / in_b;
                default: out = 'b0;
            endcase

            3'b101 : case (funct7)
                7'b0000000 : out = in_a >> in_b;
                // 7'b0000001 : out = in_a / in_b;
                7'b0100000 : out = in_a >>> in_b;
                default: out = 'b0;
            endcase

            3'b110 : case (funct7)
                7'b0000000 : out = in_a | in_b;
                // 7'b0000001 : out = in_a % in_b;
                default: out = 'b0;
            endcase

            3'b111 : case (funct7)
                7'b0000000 : out = in_a & in_b;
                // 7'b0000001 : out = in_a % in_b;
                default: out = 'b0;
            endcase
        endcase
    end
    
endmodule
`endif