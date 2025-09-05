module pipereg_mem_write #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    // Register Control Signals
    input               clk,
    input               rst_n,
    input               flush_write,
    
    // Control Unit Signals
    input               regwrite_mem,
    output reg          regwrite_write,

    input       [1:0]   result_src_mem,
    output reg  [1:0]   result_src_write,

    // Data and Address
    input       [DWIDTH-1:0]    alu_result_mem,
    output reg  [DWIDTH-1:0]    alu_result_write,

    input       [DWIDTH-1:0]    read_data_mem,
    output reg  [DWIDTH-1:0]    read_data_write,

    input       [       4:0]    rd_mem,
    output reg  [       4:0]    rd_write,

    input       [AWIDTH-1:0]    pc_next_mem,
    output reg  [AWIDTH-1:0]    pc_next_write

);
    
    task reset;
    begin
        regwrite_write      <= 0;
        result_src_write    <= 0;
        alu_result_write    <= 0;
        read_data_write     <= 0;
        rd_write            <= 0;
        pc_next_write       <= 0;
    end
    endtask

    initial reset;

    always @(posedge clk) begin
        
        if (!rst_n || flush_write) reset;

        else begin
            regwrite_write      <= regwrite_mem;
            result_src_write    <= result_src_mem;
            alu_result_write    <= alu_result_mem;
            read_data_write     <= read_data_mem;
            rd_write            <= rd_mem;
            pc_next_write       <= pc_next_mem;
        end

    end

endmodule