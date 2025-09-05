`ifndef MUX_DEFINED
`define MUX_DEFINED

module mux4 #(
    parameter WIDTH = 32
) (
    input        [WIDTH-1:0] src1_i,
    input        [WIDTH-1:0] src2_i,
    input        [WIDTH-1:0] src3_i,
    input        [WIDTH-1:0] src4_i,
    input        [      1:0] select_i,
    output logic [WIDTH-1:0] mux_out
);
    
    always @*
        unique case (select_i)
            2'b00 : mux_out = src1_i;
            2'b01 : mux_out = src2_i;
            2'b10 : mux_out = src3_i;
            2'b11 : mux_out = src4_i;
        endcase

endmodule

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