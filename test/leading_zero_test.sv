`include "src/alu_operators/leading_zero_counter.sv"
`timescale 1ns/100ps

module leading_zero_test;
    
    `ifdef BIT16
        localparam DWIDTH = 16;
    `elsif BIT8
        localparam DWIDTH = 8;
    `else
        localparam DWIDTH = 53;         // MODIFY THIS FOR CUSTOM BIT WIDTH
    `endif
    
    localparam NUMTEST = 2**25;
    logic [DWIDTH-1:0] in;
    logic [$clog2(DWIDTH):0] out;

    logic [$clog2(DWIDTH):0] exp;

    leading_zero_counter #(DWIDTH) zero (.*);

    int testcount = 0;

    initial begin
        repeat (NUMTEST) begin
            // in = testcount;
            if (testcount == 0)
                in = DWIDTH'(0);
            else
                in = DWIDTH'({2{$urandom}});
            #1;
            GetZeroCount(in, exp);
            #1;
            
            testcount++;

            assert (exp == out)
                // $display("%3d PASSED -> In: %h Out: %2d Exp: %2d", testcount-1, in, out, exp); 
            else begin
                $display("%3d FAILED -> In: %h Out: %2d Exp: %2d", testcount-1, in, out, exp); 
                $finish;
            end

        end

        $display("TEST PASSED");
        $finish;

    end

    task automatic GetZeroCount (input logic [DWIDTH-1:0] in, output [$clog2(DWIDTH):0] out);
        bit [$clog2(DWIDTH):0] count = 0;
        bit current_bit;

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
