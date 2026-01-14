`ifdef VERILATOR
    `include "src/fpga_top/lcd_driver.sv"
`endif

`timescale 1us/100ns

module lcd_driver_tb;
    
    parameter FREQ      = 250000;       // In Hz
    localparam DELAY    = ((1.0 / FREQ) / 2) * 1e6;

    logic         rst;
    logic         clk;
    logic [63:0]  line1;
    logic [15:0]  hex_char1;
    logic [63:0]  line2;
    logic [15:0]  hex_char2;
    logic         refresh_disp;
    logic         lcd_rs;
    logic         lcd_rw;
    logic         lcd_en;
    wire [ 3:0]  lcd_data;

    lcd_driver driver (.*);

    initial begin
        clk = 0;
        forever #DELAY clk = ~clk;
    end

    initial begin
        rst             = 0;
        line1           = 64'h0123_4567_89AB_CDEF;
        hex_char1       = {16{1'b1}};
        line2           = 64'h1111_2222_3333_4444;
        hex_char2       = {16{1'b1}};
        refresh_disp    = 0;
        
        #(DELAY); rst = 1;

        #(DELAY*5);
        rst = 0;

        #(DELAY*150000);
        refresh_disp    = 1;

        #(DELAY*10);
        refresh_disp    = 0;

        #(DELAY*10000);
        line1           = 64'hAAAA_BBBB_CCCC_DDDD;
        hex_char1       = {16{1'b1}};
        line2           = 64'h7777_8888_9999_0000;
        hex_char2       = {16{1'b1}};
        refresh_disp    = 1;

        #(DELAY*10);
        refresh_disp    = 0;

        #(DELAY*10000);
        
        #(DELAY*5);
        rst = 1;

        #(DELAY*10)
        rst = 0;

        #(DELAY*10000);

        $finish;
    end

endmodule
