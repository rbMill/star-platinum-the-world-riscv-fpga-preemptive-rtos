`ifndef PC_DEFINED
`define PC_DEFINED

module pc #(
    parameter AWIDTH = 32
) (
    input               clk,
    input               ld_i,
    input               cnt_en_n,
    input       [AWIDTH-1:0] addr_i,
    output reg  [AWIDTH-1:0] pc_o,
    output      [AWIDTH-1:0] pc_next_o
);
    
    assign pc_next_o = pc_o + 4;

    always @(posedge clk) begin
        
        if (ld_i)
            pc_o <= addr_i;
        else if (!cnt_en_n)
            pc_o <= pc_next_o;

    end
    
endmodule
`endif