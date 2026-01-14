`timescale 1us/100ns

`ifdef VERILATOR
    `include "src/fpga_top/uni_addsub_top.sv"
`endif
module uni_addsub_top_tb;

    logic         ext_rst;
    logic [7:0]   sw;
    logic [4:0]   btn;
    logic         lcd_rs;
    logic         lcd_rw;
    logic         lcd_en;
    wire  [ 3:0]  lcd_data;

    uni_addsub_top dut (.*);

    initial begin
        ext_rst = 0;
        sw      = 0;
        btn     = 0;

        #(200*1000);
        ext_rst = 1;
        #10;
        ext_rst = 0;
        sw = 8'h12;
        #10;
        btn[4] = 1;
        #1000;
        btn[4] = 0;

        #10000;
        $finish;
    end

endmodule
