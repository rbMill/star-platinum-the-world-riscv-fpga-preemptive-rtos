`include "src/alu_operators/b_shift.sv"
`include "test/packages/param.sv"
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

    initial begin

        repeat (TESTNUM) begin
            in  = $random;
            s   = $random;
            lr  = $random;
            m   = $random;

            exp = lr ? ( m ? ( in >>> s ) : ( in >> s ) ) : (in << s);
            #5;
            assert (out == exp) begin
                `ifdef PASS
                    $display("lr = %b, m = %b, s = %0d, Exp = %b, Act = %b -> PASSED", lr, m, s, exp, out);
                `endif
            end
            else begin
                $display("lr = %b, m = %b, s = %0d, Exp = %b, Act = %b -> FAILED", lr, m, s, exp, out);
                $error("TEST FAILED");
            end
        end

        $display("TEST PASSED");
        $finish;
    end
    
endmodule
