`include "src/alu_operators/lzc.sv"

`timescale 1ns/100ps

/*
    Leading One Detector from Leading Zero Counter

    Output:
        If the number is all 0's, the output will be all 1's
            example: 0000 0000 ===> Output = 1111
        Otherwise, the output wil be the position of the leading 1 from MSB (position starts at 1 not 0)
            example: 0000 1000 ===> Output = 0101 or 5
            example: 1000 0000 ===> Output = 0001 or 1
            example: 0000 0001 ===> Output = 1000 or 8
*/

module lod #(
    parameter DWIDTH = 8, 
    localparam OUTWIDTH = $clog2(DWIDTH)
)(
    input   logic [DWIDTH-1:0] in,
    output  logic [OUTWIDTH:0] out
);

    logic [OUTWIDTH:0] zero_count;

    lzc #(DWIDTH) zero_counter (.in(in), .out(zero_count));
    
    always_comb begin : blockName
        out = zero_count + 1;
    end

endmodule