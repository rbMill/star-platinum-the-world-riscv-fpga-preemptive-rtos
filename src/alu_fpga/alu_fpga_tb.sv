`timescale 1ns/100ps

module alu_fpga_tb;
    
    bit clk;
    bit rst_sw;

    bit notest_led;
    bit runningtest_led;
    bit donetest_led;
    bit error_led;
    
    alu_fpga dut (.*);
    
    initial begin
        clk = 0;
        forever #1 clk = ~clk;
    end

    initial begin
        $dumpfile("src/alu_fpga/alu_fpga.fst");
        $dumpvars(0, dut);
    end

    initial begin
        #(100us);
        $error("\n\nTIMEOUT\n");
    end

    initial begin
        
        rst_sw = 0;
        repeat (10) @(posedge clk);
        rst_sw = 1;

        @(negedge donetest_led);
        repeat (10) @(posedge clk);

        $finish();

    end

endmodule