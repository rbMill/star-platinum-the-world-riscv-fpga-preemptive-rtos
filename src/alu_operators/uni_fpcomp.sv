`ifdef VERILATOR
    `include "src/alu_operators/fp_comp.sv"
`endif

//  ALU Control
module uni_fpcomp #(
    parameter MWIDTH       = 52,
    parameter EWIDTH       = 11
)(
    input  logic [63:0] opa_i,
    input  logic [63:0] opb_i,
    input  logic [3:0]  ctrl_i,
    output logic [63:0] out_o,
    output logic        nv_o
);

    // Precision detection (SP or DP)
    logic isDouble;
    always_comb begin
        case (ctrl_i)
            4'b1000, 4'b1001, 4'b1010, 4'b1011, 4'b1100: isDouble = 1'b1;
            default: isDouble = 1'b0;
        endcase
    end

    // Comparator signals
    logic gt, lt, eq;
    fp_comp #(MWIDTH, EWIDTH) comparator (
        .opA(opa_i),
        .opB(opb_i),
        .isDouble(isDouble),
        .gt(gt),
        .lt(lt),
        .eq(eq)
    );

    // Min/Max values
    logic [63:0] min_val, max_val;
    always_comb begin
        min_val = lt ? opa_i : opb_i;
        max_val = lt ? opb_i : opa_i;
    end

    // Output selection based on ALU CTRL
    always_comb begin
        unique case (ctrl_i)
            4'b0000, 4'b1000: out_o = {63'd0, eq};       // FP EQ
            4'b0001, 4'b1001: out_o = {63'd0, lt};       // FP LT
            4'b0010, 4'b1010: out_o = {63'd0, (lt || eq)}; // FP LE
            4'b0011, 4'b1011: out_o = min_val;           // FP Min
            4'b0100, 4'b1100: out_o = max_val;           // FP Max
            default:           out_o = 64'd0;            // No Operation
        endcase
    end

endmodule