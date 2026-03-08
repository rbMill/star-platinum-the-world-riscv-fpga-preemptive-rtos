`ifdef VERILATOR
    `include "src/alu_operators/magcomp.sv"
`endif 

module int_comp (
    input logic [31:0] opa_i, opb_i,
    input logic [2:0] ctrl_i, 
    output logic [31:0] out
);

    logic gt, lt, eq, sign_comp, lt_s, gt_s;
    
    magcomp us (opa_i, opb_i, gt, lt, eq);

    always_comb begin : LT_SIGNED
        sign_comp = opa_i[31] ^ opb_i[31];            // 1 if different, 0 if same 
        lt_s = sign_comp? (opa_i[31]? 1'b1: 1'b0) : lt;
        gt_s = sign_comp? (opa_i[31]? 1'b0: 1'b1) : gt;
    end

    always_comb begin : CONTROL
        case (ctrl_i)
            3'd0: out = lt_s;                    // LT
            3'd1: out = lt;                      // LT(U)
            3'd2: out = gt_s | eq;                    // GT_EQ
            3'd3: out = gt | eq;                 // GT_EQ (U)
            3'd4: out = eq;                      // EQ
            3'd5: out = {31'd0,~eq};             // NEQ
            3'd6: out = lt_s? opa_i : opb_i ;      // MIN
            3'd7: out = lt_s? opb_i : opa_i;       // MAX
        endcase
    end
endmodule
