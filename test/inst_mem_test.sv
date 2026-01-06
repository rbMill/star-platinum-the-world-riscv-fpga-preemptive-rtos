`ifdef VERILATOR
    `include "src/inst_memory.v"
`endif 

module tb_inst_mem;

    integer i;
    reg [15:0] addr;
    wire [31:0] data;

    inst_mem dut (
        .addr_i  (addr),
        .data_o  (data)
    );

    initial begin
        
        addr = 0;

        for (i = 0; i < 8; i = i + 1) begin
            #1 $displayh(data);
            addr <= addr + 1;
        end
    end

endmodule