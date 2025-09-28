`include "src/alu_operators/kogge_stone.sv"

module kogge_test;

    localparam DWIDTH = 32;
    logic [DWIDTH - 1 : 0] inA, inB;
    logic [DWIDTH - 1 : 0] out;

    kogge_stone #DWIDTH ks (.*);

    initial begin
        repeat (10) begin
            inA = $urandom;
            inB = $urandom;
            #1
            assert (inA + inB == out) 
            else   $display("%d %d : %d", inA, inB, out);
        end
    end
    
endmodule