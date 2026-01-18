`timescale 1us/1ns

module uni_addsub_quartus_tb;
    
    parameter FREQ = 50_000_000;
    parameter TARG_FREQ = 250_000;
    parameter PERIOD = (1.0 / FREQ) * 1e6;
    parameter TARG_PERIOD = (1.0 / TARG_FREQ) * 1e6;

    logic clk = 0;
    logic rst_n;
    logic [17:0] sw;
    logic [ 3:1] btn_n;
    logic        lcd_en;
    logic        lcd_rw;
    logic        lcd_rs;
    wire  [ 3:0] lcd_data;

    uni_addsub_top_v2 DUT (
        .clk        (clk),
        .rst_n      (rst_n),
        .sw         (sw),
        .btn_n      (btn_n),
        .lcd_en     (lcd_en),
        .lcd_rw     (lcd_rw),
        .lcd_rs     (lcd_rs),
        .lcd_data   (lcd_data)
    );

    always #(PERIOD/2) clk = ~clk;

    initial begin
        rst_n = 0;
        sw = 0;
        btn_n = 3'b111;
        #(5);
        rst_n = 1;
        #(100_000);
        sw[17:16] = 2'b00;
        sw[15: 0] = 16'hFFFF;
        #(5);
        btn_n[3] = 0;
        #(10);
        btn_n[3] = 1;
        #(1_000);
        sw[17:16] = 2'b00;
        sw[15: 0] = 16'h0000;
        #(5);
        btn_n[1] = 0;
        #(10);
        btn_n[1] = 1;
        #(1_000);

        // Checks Inputs
        sw[17:16] = 2'b10;
        btn_n[1] = 0;
        #(10);
        btn_n[1] = 1;
        #(1_000);
        btn_n[1] = 0;
        #(10);
        btn_n[1] = 1;
        #(1_000);
        btn_n[1] = 0;
        #(10);
        btn_n[1] = 1;
        #(1_000);

        // Checks Outputs
        sw[17:16] = 2'b11;
        btn_n[1] = 0;
        #(10);
        btn_n[1] = 1;
        #(1_000);
        btn_n[1] = 0;
        #(10);
        btn_n[1] = 1;
        #(1_000);

        $finish;

    end

endmodule