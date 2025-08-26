`ifndef ALU_DEFINED
`include "src/alu.sv"
`endif

`define DWIDTH 32
`timescale 1ns/1ns

module tb_alu;

reg [`DWIDTH-1:0] in_a;
reg [`DWIDTH-1:0] in_b;
reg [6:0] opcode;
reg [2:0] funct3;
reg [6:0] funct7;


wire [`DWIDTH-1:0] out;

alu 
dut (
    .in_a (in_a),
    .in_b (in_b),
    .opcode (opcode),
    .funct3 (funct3),
    .funct7 (funct7),
    .out (out)
);

`ifdef TEST_WAV
    initial begin
        $dumpfile("testbuild/tb_alu.vcd");
        $dumpvars(0, tb_alu);
    end
`endif

initial begin
    opcode = 7'b0110011;
    funct3 = 3'd0;
    funct7 = 7'd0;
    repeat (100) begin
        in_a = $random;
        in_b = $random;
        #0 assert (out == 32'(in_a + in_b)) else $error("ALU: Funct3: 0x%h, Funct7: 0x%2h", funct3, funct7);
        #1;
    end

    #10 funct7 = 7'h01;
    #0 assert (out == 32'($signed(in_a) * $signed(in_b))) $display("TEST PASSED"); else $error("ALU: Funct3: 0x%h, Funct7: 0x%2h", funct3, funct7);
    #10 funct7 = 7'h20;
    #0 assert (out == 32'($signed(in_a) - $signed(in_b))) $display("TEST PASSED"); else $error("ALU: Funct3: 0x%h, Funct7: 0x%2h", funct3, funct7);
end

endmodule
`default_nettype wire