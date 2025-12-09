`include "src/alu_operators/b_shift.sv"
`timescale 1ns/100ps
module b_shift_test;
    
    localparam DWIDTH = 32;
    localparam SWIDTH = $clog2(DWIDTH);
    logic                         m;
    logic                         lr;
    logic signed [DWIDTH - 1 : 0] in;
    logic        [DWIDTH - 1 : 0] out;
    logic        [DWIDTH - 1 : 0] exp;
    logic        [SWIDTH - 1 : 0] s;

    b_shift #(DWIDTH) b (.*);

    initial begin

        repeat (2**15) begin
            in = $random;
            s = 5'($random);
            lr = 1'($random);
            m = 1'($random);

            exp = lr ? ( m ? ( in >>> s ) : ( in >> s ) ) : (in << s);
            #5;
            // $display("In = %32b", in);
            assert (out == exp) begin
                $display("lr = %1b, m = %1b, s = %0d, Exp = %32b, Act = %32b -> PASSED", lr, m, s, exp, out);
            end
            else begin
                $display("lr = %1b, m = %1b, s = %0d, Exp = %32b, Act = %32b -> FAILED", lr, m, s, exp, out);
                $finish;
            end
        end

        $display("TEST PASSED");
        $finish;
    end
    
endmodule
