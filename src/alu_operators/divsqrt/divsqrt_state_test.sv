`timescale 1ns/100ps
module divsqrt_state_test;
    logic       clk;
    logic       rst_n;
    logic       valid_i;
    logic [2:0] ctrl_i;
    logic [3:0] state_o;

    divsqrt_state dut (.*);

    initial begin
        clk = 0;
        forever #1 clk = ~clk; 
    end

    initial begin
        $dumpfile("divsqrt_state.vcd");
        $dumpvars(0, dut);
    end

    initial begin
        rst_n   = 0;
        valid_i = 0;
        ctrl_i  = 0;

        @(posedge clk);
        rst_n   = 1;
        @(posedge clk);
        #0.5;
        valid_i = 1;
        ctrl_i  = 0;
        repeat (6) @(posedge clk);

        $finish();
    end

endmodule