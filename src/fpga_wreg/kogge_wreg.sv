`timescale 1ns/100ps

/*
    IMPORTANT NOTE:
    Works on 5-8, 17 onwards but I haven't tried all the remaining bit widths
        The higher bit widths that I tested (using 100 random seeds) were:
            106, 64, 53, 52, 32
            
        Run tests first if you are using bitwidths that I did not test.

    Does not work on 1-4,9-16, that is why I used DWIDTH = 17 for DWITDH = 9 to 16
*/

module kogge_wreg #(parameter DWIDTH = 116) (
    input   logic               clk,
    input   logic               cin,
    input   logic [DWIDTH-1:0]  op_a,
    input   logic [DWIDTH-1:0]  op_b,
    output  logic [DWIDTH-1:0]  sum
);
    
    logic               cin_reg;
    logic [DWIDTH-1:0]  op_a_reg;
    logic [DWIDTH-1:0]  op_b_reg;
    logic [DWIDTH-1:0]  sum_net;

    always_ff @( posedge clk ) begin
        cin_reg     <= cin;
        op_a_reg    <= op_a;
        op_b_reg    <= op_b;
        sum         <= sum_net;
    end

    kogge #(DWIDTH) ks (.cin_i(cin_reg),
                        .opa_i(op_a_reg),
                        .opb_i(op_b_reg),
                        .sum_o(sum_net));

endmodule
