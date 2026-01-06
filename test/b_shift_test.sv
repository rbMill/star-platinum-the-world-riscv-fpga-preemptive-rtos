`ifdef VERILATOR
    `include "src/alu_operators/b_shift.sv"
    `include "include/param.sv"
`endif 

`timescale 1ns/100ps

import param::*;
module b_shift_test;
 
    logic                               m;
    logic                               lr;
    logic signed [      DWIDTH - 1 : 0] in;
    logic        [      DWIDTH - 1 : 0] out;
    logic        [      DWIDTH - 1 : 0] exp;
    logic        [  INT_SWIDTH - 1 : 0] s;

    b_shift #(DWIDTH) b (.*);

    class rand_class;

        rand bit signed [    DWIDTH-1:0] in;
        rand bit        [INT_SWIDTH-1:0] s;
        rand bit                         lr;
        rand bit                         m;

    endclass //rndm

    rand_class rndm = new();

    initial begin
        repeat (TESTNUM) begin
            void'(rndm.randomize());
            in  = rndm.in;
            s   = rndm.s;
            lr  = rndm.lr;
            m   = rndm.m;

            exp = lr ? ( m ? ( in >>> s ) : ( in >> s ) ) : (in << s);
            #5;
            assert (out == exp) begin
                `ifdef PASS
                    $display("lr = %b, m = %b, s = %0d, Exp = %b, Act = %b -> PASSED", lr, m, s, exp, out);
                `endif
            end
            else begin
                $display("lr = %b, m = %b, s = %0d \nInp = %b \nExp = %b \nAct = %b -> FAILED", lr, m, s, rndm.in, exp, out);
                $error("TEST FAILED");
            end
        end

        $display("TEST PASSED");
        $finish;
    end
    
endmodule
