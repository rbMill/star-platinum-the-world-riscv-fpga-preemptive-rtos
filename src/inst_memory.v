module inst_mem #(
    parameter AWIDTH = 16,
    parameter DWIDTH = 32
) (
    input   [AWIDTH-1:0] addr_i,
    output  [DWIDTH-1:0] data_o
);

    reg [DWIDTH-1:0] mem [0:2**AWIDTH-1];

    initial begin
        $readmemh("src/inst.mem", mem, 0, 7);
    end

    assign data_o = mem[addr_i];
endmodule