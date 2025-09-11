`ifndef MUX2_1_DEFINED
`define MUX2_1_DEFINED

module mux2 #(
    parameter WIDTH = 32
) (
    input   [WIDTH-1:0] src1_i,
    input   [WIDTH-1:0] src2_i,
    input               select_i,
    output  [WIDTH-1:0] mux_out
);
    
    assign mux_out = select_i ? src2_i : src1_i;

endmodule
`endif