module data_mem #(
    parameter DWIDTH = 32,
    parameter AWIDTH = 32
) (

    input                   clk,
    input                   write_en,
    input      [AWIDTH-1:0] addr_i,
    input      [DWIDTH-1:0] data_i,
    output reg [DWIDTH-1:0] data_o
);

    reg [DWIDTH-1:0] mem [2**AWIDTH-1:0];

    always @(negedge clk) begin
        if (!write_en)
            data_o <= mem[addr_i];
    end
    
    always @(posedge clk) begin
        if (write_en)
            mem[addr_i] <= data_i;
    end

endmodule