module kogge #(
    parameter DWIDTH = 32
) (
    input   logic [DWIDTH-1:0] op_a,
    input   logic [DWIDTH-1:0] op_b,
    output  logic [DWIDTH-1:0] sum
);
    
    logic [DWIDTH - 1 : 0] prop [$clog2(DWIDTH) - 1 : 0];
    logic [DWIDTH - 1 : 0] genc [$clog2(DWIDTH)     : 0];

    always_comb begin
        
        // Pre-Processing Stage
        prop[0] = op_a ^ op_b;
        genc[0] = op_a & op_b;

        // Carry Generating Stage
        for (int i = 1; i <= $clog2(DWIDTH) ; i++ ) begin
            // Black Cells
            if (i < $clog2(DWIDTH)) begin
                for (int j = 2**i; j < DWIDTH; j++) begin
                    prop[i][j] = prop[i-1][j] & prop[i-1][j-(2**(i-1))]; 
                    genc[i][j] = genc[i-1][j] | (genc[i-1][j-(2**(i-1))] & prop[i-1][j]);
                end
            end
            // Gray Cells
            for(int j = 2**(i-1) ; j < 2**i; j++) begin
                if (j == 2**(i-1))  genc[$clog2(DWIDTH)][j] = genc[i-1][j] | (genc[0][0]                         & prop[i-1][j]);
                else                genc[$clog2(DWIDTH)][j] = genc[i-1][j] | (genc[$clog2(DWIDTH)][j-(2**(i-1))] & prop[i-1][j]);
            end
        end
        genc[$clog2(DWIDTH)][0] = genc[0][0];

        // Post-Processing Stages
        sum[0] = prop[0][0];
        for (int i = 1 ; i < DWIDTH ; i++)begin
            sum[i] = prop[0][i] ^ genc[$clog2(DWIDTH)][i-1];
        end
    end

endmodule