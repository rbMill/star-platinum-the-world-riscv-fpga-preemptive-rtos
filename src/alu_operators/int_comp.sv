`include "src/alu_operators/magcomp.sv"


module int_comp (
    input logic [31:0] op_a, op_b,
    input logic [2:0] ctrl, 
    output logic [31:0] out);

    logic [31:0] diff;
    logic gt, lt, eq, sign_comp, lt_s;
    
    magcomp us(op_a, op_b, gt, lt, eq )

    always_comb begin : LT_SIGNED
        sign_comp = op_a[31] ^ op_b[31];            // 1 if different, 0 if same 
        lt_s = sign_comp? (op_a[31]? 1: 0) : (op_a[31]? ~lt:lt);
    end

    always_comb begin : CONTROL
        always @(ctrl) begin
            case (ctrl)
                3'd0: out = lt_s;                    // LT
                3'd1: out = lt;                      // LT(U)
                3'd2: out = ~lt_s;                   // GT_EQ
                3'd3: out = gt;                      // GT_EQ (U)
                3'd4: out = eq;                      // EQ
                3'd5: out = ~eq;                     // NEQ
                3'd6: out = lt_s? op_a : op_b ;      // MIN
                3'd7: out = lt_s? op_b : op_a;       // MAX
            endcase
        end
    end
endmodule
