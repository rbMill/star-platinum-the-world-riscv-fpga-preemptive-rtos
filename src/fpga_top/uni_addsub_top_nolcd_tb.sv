module uni_addsub_top_nolcd_tb;
    
    localparam BTN_C = 0;
    localparam BTN_N = 1;
    localparam BTN_E = 2;
    localparam BTN_S = 3;
    localparam BTN_W = 4;

    logic clk;
    logic ext_rst;
    logic [4:0] btn;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [7:0]  rm_ctrl;
    logic [7:0]  led;
    logic [7:0]  sw;

    uni_addsub_top_nolcd DUT (.clk(clk),
                              .ext_rst(ext_rst),
                              .sw(sw),
                              .btn(btn),
                              .led(led));

    always #1 clk = ~clk;

    initial begin
        op_a = 64'h0000_0000_0000_0005;
        op_b = 64'h0000_0000_0000_0003;
        rm_ctrl = 8'b0000_0000;
        ext_rst = 1;
        btn = 5'b00000;

        #5;
        ext_rst = 0;

        for (int i = 0; i < 8; i++) begin
            sw = op_a[8*(i+1)-1 -: 8];
            #3;
            btn[BTN_W] = 1;
            #10;
            btn[BTN_W] = 0;
            #2;
        end

        for (int i = 0; i < 8; i++) begin
            sw = op_b[8*(i+1)-1 -: 8];
            #3;
            btn[BTN_E] = 1;
            #10;
            btn[BTN_E] = 0;
            #2;
        end

        sw = rm_ctrl;
        #3;
        btn[BTN_N] = 1;
        #10;
        btn[BTN_N] = 0;
        #10;

        for (int i = 0; i < 3 ; i++ ) begin
            btn[BTN_S] = 1;
            #10;
            btn[BTN_S] = 0;
            #2;
        end

        for (int i = 0; i < 8; i++) begin
            btn[BTN_C] = 1;
            #10;
            btn[BTN_C] = 0;
            #2;
        end

        #10;
        $finish;
    end

endmodule