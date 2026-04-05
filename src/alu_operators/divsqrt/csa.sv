module csa #(parameter DWIDTH = 116
)(
    input   logic [DWIDTH-1:0] opa_i,
    input   logic [DWIDTH-1:0] opb_i,
    input   logic [DWIDTH-1:0] opc_i,
    output  logic [DWIDTH-1:0] sum_o,
    output  logic [DWIDTH-1:0] carry_o
);
    
    always_comb begin : SUM_OUTPUT
        sum_o = opa_i ^ opb_i ^ opc_i;
    end

    always_comb begin : CARRY_OUTPUT
        carry_o = (opa_i & opb_i) | (opb_i & opc_i) | (opa_i & opc_i);
    end

endmodule