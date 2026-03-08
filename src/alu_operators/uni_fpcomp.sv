`ifdef VERILATOR
    `include "src/alu_operators/fp_comp.sv"
`endif

module uni_fpcomp #(
    parameter MWIDTH       = 52,
    parameter EWIDTH       = 11
)(
    input  logic [63:0] opa_i,
    input  logic [63:0] opb_i,
    input  logic [3:0]  ctrl_i,
    output logic [63:0] out_o,
    output logic        nv_o   // Invalid operation flag
);

    // Precision detection (Ctrl: 1000-1100-DP, the rest-SP)
    logic isDouble;
    always_comb begin
        case (ctrl_i)
            4'b1000, 4'b1001, 4'b1010, 4'b1011, 4'b1100: isDouble = 1'b1;
            default: isDouble = 1'b0;
        endcase
    end

    // Instantiate Comparator
    logic gt, lt, eq;
    fp_comp #(MWIDTH, EWIDTH) comparator (
        .opA(opa_i),
        .opB(opb_i),
        .isDouble(isDouble),
        .gt(gt),
        .lt(lt),
        .eq(eq),
        .nv(nv_o)
    );

    // 3. Min/Max Selection Logic
logic [63:0] min_val, max_val;
always_comb begin
    // Default: just pick operands
    min_val = opa_i;
    max_val = opa_i;

    if (nv_o) begin
        // If either operand is NaN, propagate NaN
        min_val = 64'h7FF8000000000000; // canonical NaN
        max_val = 64'h7FF8000000000000;
    end else if (eq) begin
        // Handle signed zero case
        if (opa_i[63] != opb_i[63]) begin
            // If equal but signs differ, choose -0.0 for min, +0.0 for max
            min_val = (opa_i[63]) ? opa_i : opb_i; // pick negative zero
            max_val = (opa_i[63]) ? opb_i : opa_i; // pick positive zero
        end else begin
            // Equal and same sign → return either
            min_val = opa_i;
            max_val = opa_i;
        end
    end else begin
        // Normal comparisons
        min_val = lt ? opa_i : opb_i;
        max_val = gt ? opa_i : opb_i;
    end
end

    // 4. Output Mux
    always_comb begin
    unique case (ctrl_i)
        // SP       DP
        4'b0000, 4'b1000: out_o = eq ? 64'd1 : 64'd0;           // FP EQ
        4'b0001, 4'b1001: out_o = lt ? 64'd1 : 64'd0;           // FP LT
       4'b0010, 4'b1010: out_o = (lt || eq) ? 64'd1 : 64'd0;    // FP LE
        4'b0011, 4'b1011: out_o = min_val;                      // FP Min
        4'b0100, 4'b1100: out_o = max_val;                      // FP Max
        default: out_o = 64'd0;
    endcase
    end

endmodule
