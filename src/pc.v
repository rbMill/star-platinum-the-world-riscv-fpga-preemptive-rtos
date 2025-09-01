`ifndef PC_DEFINED
`define PC_DEFINED

module pc #(
    parameter AWIDTH = 32
) (
    input                   clk_i,
    input                   rst_i,
    input                   stallF_n,
    input                   pcsrce_i,
    input      [AWIDTH-1:0] addr_i,
    output reg [AWIDTH-1:0] addr_o
);

    always @(posedge clk_i) begin
        if (rst_i)
            addr_o = {AWIDTH{1'b0}};
        else if (pcsrce_i)
            addr_o = addr_i;
        else if (~stallF_n)
            addr_o = addr_o + 4;
    end
    
endmodule
`endif