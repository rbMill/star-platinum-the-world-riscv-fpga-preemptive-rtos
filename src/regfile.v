`ifndef REGFILE_DEFINED
`define REGFILE_DEFINED

module regfile #(
    parameter AWIDTH = 5,
    parameter DWIDTH = 32
) (
    input                   clk,
    input                   rst,
    input                   wr,
    input                   data1_en,
    input                   data2_en,
    input      [AWIDTH-1:0] data1_ptr,
    input      [AWIDTH-1:0] data2_ptr,
    input      [AWIDTH-1:0] wr_ptr,
    input      [DWIDTH-1:0] data_in,
    output reg [DWIDTH-1:0] data1,
    output reg [DWIDTH-1:0] data2
);

    integer i;
    reg [DWIDTH-1:0] mem [2**AWIDTH-1:0];

    always @(posedge clk) begin

        if (rst)
            for (i = 0; i < 2**AWIDTH; i++) begin
                mem[i] = 0;
            end
        else if (wr && wr_ptr > 0)
            mem[wr_ptr] = data_in;

    end

    assign data1 = data1_en ? mem[data1_ptr] : 'bz;
    assign data2 = data2_en ? mem[data2_ptr] : 'bz;
    
endmodule
`endif