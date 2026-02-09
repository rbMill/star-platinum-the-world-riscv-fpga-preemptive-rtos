`ifdef VERILATOR
    `include "src/alu_operators/addsub.sv"
`endif 

module magcomp #(
    parameter DWIDTH = 108
) (
    input   logic [DWIDTH-1:0] opa_i,
    input   logic [DWIDTH-1:0] opb_i,
    output  logic              gt_o,
    output  logic              lt_o,
    output  logic              eq_o
);
    
    logic [DWIDTH:0] diff;

    addsub #(DWIDTH+1) subtractor ( .opa_i(opa_i),
                                    .opb_i(opb_i),
                                    .mode_i(1),
                                    .out(diff)); 

    always_comb begin : OUTPUTS
        if(diff[DWIDTH]) begin
            lt_o = 1;
            eq_o = 0;
            gt_o = 0;
        end
        else begin
            lt_o = 0;
            eq_o = ~|diff[DWIDTH-1:0];    // If diff is all 0, opa_i must be equal to opb_i
            gt_o = ~eq_o;                   
        end
    end

endmodule