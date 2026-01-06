`ifdef VERILATOR
    `include "src/alu_operators/addsub.sv"
`endif 

module magcomp #(
    parameter DWIDTH = 32
) (
    input   logic [DWIDTH-1:0] op_a,
    input   logic [DWIDTH-1:0] op_b,
    output  logic              gt,
    output  logic              lt,
    output  logic              eq
);
    
    logic [DWIDTH:0] diff;

    addsub #(DWIDTH+1) subtractor ( .op_a(op_a),
                                    .op_b(op_b),
                                    .mode(1),
                                    .out(diff)); 

    always_comb begin : OUTPUTS
        if(diff[DWIDTH]) begin
            lt = 1;
            eq = 0;
            gt = 0;
        end
        else begin
            lt = 0;
            eq = ~|diff[DWIDTH-1:0];    // If diff is all 0, op_a must be equal to op_b
            gt = ~eq;                   
        end
    end

endmodule