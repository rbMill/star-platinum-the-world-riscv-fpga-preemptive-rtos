`timescale 1ns/100ps

`ifdef VERILATOR
    `include "src/alu_operators/divider.sv"
`endif 

module divider_test;

    localparam DWIDTH = 53;

    logic                  clk;
    logic [DWIDTH - 1 : 0] num;
    logic [DWIDTH - 1 : 0] den;
    logic [DWIDTH - 1 : 0] q;

    divider #(DWIDTH) div (.*);

    initial begin
        clk = 0;
        forever #1 clk = ~clk;
    end

    initial begin
        num = 10;
        den = 2;

        repeat (8) #2 $display("%0d / %0d = %0d , buf_num = %0d, y = %0d, fsm = %0d", div.num, div.den, div.q, div.buf_num, div.y, div.fsm);

        #30; 
        $display("%0d / %0d = %0d , %0d, %0d", num, den, q, div.y, div.fsm);



        #1;
        $finish;
    end
endmodule
