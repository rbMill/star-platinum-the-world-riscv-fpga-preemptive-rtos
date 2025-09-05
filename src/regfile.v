`ifndef REGFILE_DEFINED
`define REGFILE_DEFINED

module regfile #(
    parameter AWIDTH = 5,
    parameter DWIDTH = 32
) (
    input                   clk,
    input                   rst_n,
    input                   wr,
    input      [AWIDTH-1:0] ad1,
    input      [AWIDTH-1:0] ad2,
    // input      [AWIDTH-1:0] ad3,
    input      [AWIDTH-1:0] rd,
    input      [DWIDTH-1:0] data_in,
    output reg [DWIDTH-1:0] data1,
    output reg [DWIDTH-1:0] data2
    // output reg [DWIDTH-1:0] data3
);

    integer i;
    reg [DWIDTH-1:0] array [2**AWIDTH-1:0];

    always @(posedge clk) begin

        if (!rst_n)
            for (i = 0; i < 2**AWIDTH; i++) begin
                array[i] = 0;
            end
        else if (wr && rd > 0)
            array[rd] = data_in;

    end

    always @(negedge clk) begin
        data1 <= array[ad1];
        data2 <= array[ad2];
        // data3 <= array[ad3];
    end
    
endmodule
`endif