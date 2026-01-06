`ifdef VERILATOR
    `include "src/alu.v"
    `include "src/constants.vh"
`endif 

module tb_alu;

    task expect_out(
        input [31:0] exp_data,
        input [31:0] data
        );

        begin
            assert (data == exp_data);
            else begin
                $display("A: %8h, B: %8h", tb_alu.in_a, tb_alu.in_b);  
                $error("ALU: EXPECTED %8h, RECEIVED %8h", exp_data, data);
                $finish(1);
            end; 
        end
    endtask

    reg [31:0] in_a;
    reg [31:0] in_b;
    reg [3:0] alu_ctrl;

    wire zero_o;
    wire [31:0] out;
    alu
    dut (
        .branch_n_i (),
        .srcA_i (in_a),
        .srcB_i (in_b),
        .alu_ctrl_i (alu_ctrl),
        .zero_o (zero_o),
        .alu_out (out)
    );

    `ifdef TEST_WAV
        initial begin
            $dumpfile("testbuild/tb_alu.vcd");
            $dumpvars(0, tb_alu);
        end
    `endif



    initial begin
        
        integer i, j;
        alu_ctrl = `ALU_ADD;
        for (i = 0; i < 2**8; i = i+1) begin
            for (j = 0; j < 2**8; j = j+1) begin
                in_a = i << 20;
                in_b = j << 20;
                #1 expect_out(32'($signed(in_a) + $signed(in_b)), tb_alu.out);
            end
        end

        $display("TEST ADD: PASSED");

        alu_ctrl = `ALU_SUB;
        for (i = 0; i < 2**8; i = i+1) begin
            for (j = 0; j < 2**8; j = j+1) begin
                in_a = i << 20;
                in_b = j << 20;
                #1 expect_out(32'($signed(in_a) - $signed(in_b)), tb_alu.out);
            end
        end

        $display("TEST SUB: PASSED");

        alu_ctrl = `ALU_SLL;
        for (i = 0; i != 2**12-1; i = i+1) begin
            for (j = 0; j < 2**6; j = j+1) begin
                in_a = i;
                in_b = j;
                #1 expect_out($unsigned(in_a) << $unsigned(in_b[4:0]), tb_alu.out);
            end
        end

        $display("TEST LSHIFT: PASSED");
    end

endmodule
`default_nettype wire