`ifdef VERILATOR
    `include "src/alu_operators/leadzero.sv"
    `include "include/param.sv"
`endif 

`timescale 1ns/100ps

import param::*;
module leadzero_test;
    
    logic [DWIDTH-1:0] in;
    logic [$clog2(DWIDTH):0] out;

    logic [$clog2(DWIDTH):0] exp;

    leadzero #(DWIDTH) zero (.*);

    int testcount = 0;

    initial begin
        repeat (TESTNUM) begin
            // in = testcount;
            if (testcount == 0)
                in = DWIDTH'(0);
            else
                in = DWIDTH'({6{$urandom}});
            #1;
            GetZeroCount(in, exp);
            #1;
            
            testcount++;

            assert (exp == out)
                `ifdef PASS
                    $display("%3d PASSED -> In: %h Out: %2d Exp: %2d", testcount-1, in, out, exp); 
                `endif
            else begin
                $display("%3d FAILED -> In: %h Out: %2d Exp: %2d", testcount-1, in, out, exp); 
                $error("TEST FAILED");
            end

        end

        $display("TEST PASSED");
        $finish;

    end

    task automatic GetZeroCount (input logic [DWIDTH-1:0] in, output [$clog2(DWIDTH):0] out);
        bit [$clog2(DWIDTH):0]  count = 0;
        bit                     current_bit;

        for (int i = 0 ; i < DWIDTH ; i++) begin
            if (in[(DWIDTH-1)-i] == 0) begin
                count++;
            end
            else begin
                out = {1'b0, count};
                break;
            end
        end
            
            out = (count == DWIDTH) ? ({{DWIDTH{1'b1}}, 1'b0}) : count;
            
    endtask
    
endmodule
