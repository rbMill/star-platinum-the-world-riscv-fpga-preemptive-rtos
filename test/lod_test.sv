`include "src/alu_operators/lod.sv"
`timescale 1ns/100ps

module lod_test;
    
    `ifdef BIT16
        localparam DWIDTH = 16;
    `elsif BIT8
        localparam DWIDTH = 8;
    `else
        localparam DWIDTH = 106;         // MODIFY THIS FOR CUSTOM BIT WIDTH
        localparam FACTOR = DWIDTH/32 + 1;
    `endif
    
    localparam NUMTEST = 2**24;
    logic [DWIDTH-1:0] in;
    logic [$clog2(DWIDTH):0] out;

    logic [$clog2(DWIDTH):0] exp;

    lod #(DWIDTH) lead1 (.*);

    int testcount = 0;

    initial begin
        repeat (NUMTEST) begin
            // in = testcount;
            if (testcount == 0)
                in = DWIDTH'(0);
            else
                in = DWIDTH'({FACTOR{$urandom}});
            #5;
            GetLead1Place(in, exp);
            #5;
            
            testcount++;

            assert (exp == out)
                // $display("%3d PASSED -> In: %b Out: %b Exp: %b", testcount-1, in, out, exp); 
                // // $display("%3d PASSED -> In: %h Out: %2d Exp: %2d", testcount-1, in, out, exp); 
            else begin
                $display("%b", lead1.zero_count);
                $display("%3d FAILED -> In: %b Out: %b Exp: %b", testcount-1, in, out, exp); 
                // $display("%3d FAILED -> In: %h Out: %2d Exp: %2d", testcount-1, in, out, exp); 
                $finish;
            end

        end

        $display("TEST PASSED");
        $finish;

    end

    task automatic GetLead1Place (input logic [DWIDTH-1:0] in, output [$clog2(DWIDTH):0] out);
        bit [$clog2(DWIDTH):0]  count = 0;
        bit                     current_bit;

        for (int i = 0 ; i < DWIDTH ; i++) begin
            count++;
            if (in[(DWIDTH-1)-i] == 1) begin
                out = count;
                break;
            end
        end
            
            out = (~|in) ? ({{DWIDTH{1'b1}}, 1'b1}) : count;
    endtask
    
endmodule
