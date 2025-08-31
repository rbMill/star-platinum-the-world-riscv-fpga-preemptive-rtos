`include "src/alu.v"

`define DWIDTH 32
`timescale 1ns/1ns

module tb_alu;

    task expect_out(
        input [`DWIDTH-1:0] exp_data,
        input [`DWIDTH-1:0] data
        );

        begin
            assert (data == exp_data);
            else begin
                $error("ALU: EXPECTED %8h, RECEIVED %8h", 32'(in_a+in_b), data);
                $finish(1);
            end; 
        end
    endtask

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
        integer i, j;
        opcode = 7'b0110011;
        funct3 = 3'd0;
        funct7 = 7'd0;

        for (i = 0; i < 2**14; i = i+1) begin
            for (j = 0; j < 2**14; j = j+1) begin : parallel_test
                in_a = i << 24;
                in_b = j << 24;
                #0 expect_out(32'($signed(in_a) + $signed(in_b)), tb_alu.out);
                #1; 
            end

            if ((i % 2**11) == (2**11-1)) $display("Testing...");
        end

        $display("TEST ADD: PASSED");

    end

endmodule
`default_nettype wire