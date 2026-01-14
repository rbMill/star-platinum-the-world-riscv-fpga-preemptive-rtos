`timescale 1us/1ns

`ifdef VERILATOR
    `include "src/fpga_top/uni_addsub_top.sv"
`endif

module uni_addsub_top_tb;

    parameter FREQ = 200_000_000;

    logic         clk;
    logic         ext_rst;
    logic [7:0]   sw;
    logic [4:0]   btn;
    logic         lcd_rs;
    logic         lcd_rw;
    logic         lcd_en;
    wire  [ 3:0]  lcd_data;

    initial begin
        clk = 0;
        forever #(0.0025) clk = ~clk;
    end

    uni_addsub_top dut (.*);

    initial begin
        ext_rst = 0;
        sw      = 0;
        btn     = 0;

        #10;
        ext_rst = 1;
        #30;
        ext_rst = 0;
        sw = 8'h12;
        #(150*1000);
        btn[4] = 1;
        #3000;
        btn[4] = 0;

        #15000;
        $finish;
    end

endmodule
