`timescale 1ns/100ps

/*
    IMPORTANT NOTE:
    Works on DWIDTH = 1 to 31 but I haven't tried all the remaining bit widths
        Additionally, the only higher bit widths that I tested (using 100 random seeds) were:
            106, 64, 53, 52, 32
            
        Run tests first if you are using bitwidths that I did not test.
*/

module kogge #(parameter DWIDTH = 32) (
    input   logic               cin_i,
    input   logic [DWIDTH-1:0]  opa_i,
    input   logic [DWIDTH-1:0]  opb_i,
    output  logic [DWIDTH-1:0]  sum_o
);

    /*verilator tracing_off*/

    generate
        if (DWIDTH < 5) begin
            assign sum_o = opa_i + opb_i + cin_i;
        end
        else if (DWIDTH > 8 && DWIDTH < 17) begin
            /*
                Does not work on 1-4,9-16, that is why I used DWIDTH = 17 for DWIDTH = 9 to 16
                With this else if condition, you can now use 9 to 16 as parameters 
                since this generate block will automatically make the parameter
                17, and then we will let the synthesizer optimize the unused bits
            */
            kogge #(17) ks (.cin_i(cin_i), .opa_i(opa_i), .opb_i(opb_i), .sum_o(sum_o));
        end
        else begin
            logic [DWIDTH - 1 : 0] prop [$clog2(DWIDTH)  : 0];
            logic [DWIDTH - 1 : 0] genc [$clog2(DWIDTH)  : 0];

            always_comb begin
                
                // Pre-Processing Stage
                prop[0][0] = opa_i[0] ^ opb_i[0] ^ cin_i;
                genc[0][0] = (opa_i[0] & opb_i[0]) || (cin_i && (opa_i[0] ^ opb_i[0]));
                prop[0][DWIDTH - 1 : 1] = opa_i[DWIDTH - 1 : 1] ^ opb_i[DWIDTH - 1 : 1];
                genc[0][DWIDTH - 1 : 1] = opa_i[DWIDTH - 1 : 1] & opb_i[DWIDTH - 1 : 1];

                // Carry Generating Stage
                for (int i = 1; i <= $clog2(DWIDTH) ; i++ ) begin
                    prop[i] = prop[i-1] &  prop[i-1] << 2**(i-1);
                    genc[i] = genc[i-1] | (genc[i-1] << 2**(i-1) & prop[i-1]);
                end

                // Post-Processing Stage
                sum_o[0] = prop[0][0];
                sum_o[DWIDTH-1:1] = prop[0][DWIDTH-1:1] ^ genc[$clog2(DWIDTH)][DWIDTH-2:0];

            end 
        end
    endgenerate


endmodule
