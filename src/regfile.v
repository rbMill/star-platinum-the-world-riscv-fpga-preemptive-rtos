`ifndef REGFILE_DEFINED
`define REGFILE_DEFINED

module regfile #(
    parameter AWIDTH = 5,
    parameter DWIDTH = 32
) (
    input                   clk,
    input                   rst_n,
    input                   wr_i,
    input      [AWIDTH-1:0] ad1_i,
    input      [AWIDTH-1:0] ad2_i,
    input      [AWIDTH-1:0] rd_i,
    input      [DWIDTH-1:0] data_i,
    output reg [DWIDTH-1:0] data1_o,
    output reg [DWIDTH-1:0] data2_o
);

    integer i;
    reg [DWIDTH-1:0] array [2**AWIDTH-1:0];

    always @(posedge clk) begin

        if (!rst_n)
            for (i = 0; i < 2**AWIDTH; i=i+1) begin
                array[i] = 0;
            end
        else if (wr_i && rd_i > 0)
            array[rd_i] = data_i;

    end

    always @(negedge clk) begin
        data1_o <= array[ad1_i];
        data2_o <= array[ad2_i];
    end
    
endmodule
`endif