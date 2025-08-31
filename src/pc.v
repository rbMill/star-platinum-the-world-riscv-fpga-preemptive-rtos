`ifndef PC_DEFINED
`define PC_DEFINED

module pc #(
    parameter AWIDTH = 32
) (
    input                   clk,
    input                   rst,
    input                   cnt_en,
    input                   ld,
    input      [AWIDTH-1:0] addr_in,
    output reg [AWIDTH-1:0] addr_out
);

    always @(posedge clk) begin
        if (rst)
            addr_out = {AWIDTH{1'b0}};
        else if (ld)
            addr_out = addr_in;
        else if (cnt_en)
            addr_out = addr_out + 4;
    end
    
endmodule
`endif