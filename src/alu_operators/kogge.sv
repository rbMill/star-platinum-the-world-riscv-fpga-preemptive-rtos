`timescale 1ns/100ps
`include "src/alu_operators/param.sv"

import param::*;
module kogge #(DWIDTH) (
    input   logic               cin = 0,
    input   logic [DWIDTH-1:0]  op_a,
    input   logic [DWIDTH-1:0]  op_b,
    output  logic [DWIDTH-1:0]  sum
);
    
    generate
        if (DWIDTH < 5) begin
            assign sum = op_a + op_b + cin;
        end
        else begin
            logic [DWIDTH - 1 : 0] prop [$clog2(DWIDTH) - 1 : 0];
            logic [DWIDTH - 1 : 0] genc [$clog2(DWIDTH)     : 0];

            always_comb begin
                
                // Pre-Processing Stage
                prop[0][0] = op_a[0] ^ op_b[0] ^ cin;
                genc[0][0] = (op_a[0] & op_b[0]) || (cin && (op_a[0] ^ op_b[0]));
                prop[0][DWIDTH - 1 : 1] = op_a[DWIDTH - 1 : 1] ^ op_b[DWIDTH - 1 : 1];
                genc[0][DWIDTH - 1 : 1] = op_a[DWIDTH - 1 : 1] & op_b[DWIDTH - 1 : 1];

                // Carry Generating Stage
                for (int i = 1; i <= $clog2(DWIDTH) ; i++ ) begin
                    prop[i] = prop[i-1] &  prop[i-1] << 2**(i-1);
                    genc[i] = genc[i-1] | (genc[i-1] << 2**(i-1) & prop[i-1]);
                end

                // Post-Processing Stage
                sum[0] = prop[0][0];
                sum[DWIDTH-1:1] = prop[0][DWIDTH-1:1] ^ genc[$clog2(DWIDTH)][DWIDTH-2:0];

            end 
        end
    endgenerate


endmodule
