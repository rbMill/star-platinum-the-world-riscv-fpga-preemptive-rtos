`timescale 1ns/100ps

module divsqrt_test;

    logic         clk;
    logic         rst_n;
    logic         valid_i;
    logic [59: 0] opa_i;
    logic [59: 0] opb_i;
    logic [11: 0] approx_i;
    logic [ 2: 0] ctrl_i;
    logic         sign_i;
    logic [59: 0] out_o;

    logic [3:0] state_o;
    divsqrt_state fsm (.*);

    divsqrt dut (.state_i(state_o), .*);

    initial begin
        $dumpfile("divsqrt.vcd");
        $dumpvars(0, dut);
    end

    initial begin
        clk = 0;
        forever #1 clk = ~clk; 
    end

    initial begin
        rst_n       = 0;
        valid_i     = 0;
        ctrl_i      = 0;
        sign_i      = 0;
        opa_i       = 0;
        opb_i       = 0;
        approx_i    = 0;

        @(posedge clk);
        rst_n       = 1;
        @(posedge clk);
        #0.5;
        valid_i     = 1;
        ctrl_i      = 0;
        opa_i       = 100;
        opb_i       = 200;
        approx_i    = 300;
        repeat (10) @(posedge clk);

        $finish();
    end

endmodule