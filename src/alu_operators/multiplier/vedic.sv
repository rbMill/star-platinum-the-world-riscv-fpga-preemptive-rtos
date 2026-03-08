`ifdef VERILATOR
    `include "src/alu_operators/ha.sv"
    `include "src/alu_operators/kogge.sv"
`endif

module vedic #(
    parameter DWIDTH = 53
) (
    input   logic [  DWIDTH-1:0] opa_i, 
    input   logic [  DWIDTH-1:0] opb_i, 
    output  logic [2*DWIDTH-1:0] prod_o
);
    
    localparam PERF_SQ = 2**$clog2(DWIDTH);

    generate
        if (DWIDTH == 2) begin
            logic a1b0, a0b1, a1b1, c1;
            always_comb begin
                prod_o[0]   = opa_i[0] && opb_i[0];
                a1b0        = opa_i[1] && opb_i[0];
                a0b1        = opa_i[0] && opb_i[1];
                a1b1        = opa_i[1] && opb_i[1];
            end
            ha h1 (.a(a1b0), .b(a0b1), .s(prod_o[1]), .c(c1));
            ha h2 (.a(a1b1), .b(c1  ), .s(prod_o[2]), .c(prod_o[3]));
        end
        else begin
            logic [  PERF_SQ-1:0] ved [3:0];
            logic [  PERF_SQ-1:0] sum [1:0];
            logic [          2:0] cout;
            logic [  PERF_SQ-1:0] prep_opa;
            logic [  PERF_SQ-1:0] prep_opb;
            logic [2*PERF_SQ-1:0] p_prod;

            always_comb begin
                prep_opa = opa_i;
                prep_opb = opb_i;
            end

            vedic #(PERF_SQ/2) v1 ( .opa_i(prep_opa[(PERF_SQ/2)-1:          0]),
                                    .opb_i(prep_opb[(PERF_SQ/2)-1:          0]),
                                    .prod_o(ved[0]));

            vedic #(PERF_SQ/2) v2 ( .opa_i(prep_opa[(PERF_SQ/2)-1:          0]),
                                    .opb_i(prep_opb[    PERF_SQ-1: (PERF_SQ/2)]),
                                    .prod_o(ved[1]));

            vedic #(PERF_SQ/2) v3 ( .opa_i(prep_opa[    PERF_SQ-1: (PERF_SQ/2)]),
                                    .opb_i(prep_opb[(PERF_SQ/2)-1:          0]),
                                    .prod_o(ved[2]));

            vedic #(PERF_SQ/2) v4 ( .opa_i(prep_opa[    PERF_SQ-1: (PERF_SQ/2)]),
                                    .opb_i(prep_opb[    PERF_SQ-1: (PERF_SQ/2)]),
                                    .prod_o(ved[3]));

            always_comb begin
                p_prod[(PERF_SQ/2)-1:0] = ved[0][(PERF_SQ/2)-1:0];
            end

            kogge #(PERF_SQ+1) k1 ( .cin_i(0),
                                    .opa_i(ved[1]),
                                    .opb_i(ved[2]),
                                    .sum_o({cout[0], sum[0]}));
            kogge #(PERF_SQ+1) k2 ( .cin_i(0),
                                    .opa_i(sum[0]),
                                    .opb_i({(PERF_SQ/2)'(0), ved[0][PERF_SQ-1:PERF_SQ/2]}),
                                    .sum_o({cout[1], sum[1]}));
            kogge #(PERF_SQ+1) k3 ( .cin_i(0),
                                    .opa_i(ved[3]),
                                    .opb_i({((PERF_SQ/2)-1)'(0), |cout[1:0] ,sum[1][PERF_SQ-1:PERF_SQ/2]}),
                                    .sum_o({cout[2], p_prod[2*PERF_SQ-1:PERF_SQ]}));

            always_comb begin
                p_prod[PERF_SQ-1:PERF_SQ/2] = sum[1][(PERF_SQ/2)-1:0];                
            end

            always_comb begin
                prod_o = p_prod;
            end

        end
    endgenerate

endmodule