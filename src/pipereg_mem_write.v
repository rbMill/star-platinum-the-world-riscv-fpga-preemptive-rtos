module pipereg_mem_write #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    // Register Control Signals
    input                       clk,
    input                       rst_n,
    input                       flush_write,
    input                       regwrite_mem,
    input       [       1:0]    result_src_mem,
    input       [DWIDTH-1:0]    alu_result_mem,
    input       [DWIDTH-1:0]    read_data_mem,
    input       [       4:0]    rd_mem,
    input       [AWIDTH-1:0]    pc_next_mem,
    output reg                  regwrite_write,
    output reg  [       1:0]    result_src_write,
    output reg  [DWIDTH-1:0]    alu_result_write,
    output reg  [DWIDTH-1:0]    read_data_write,
    output reg  [       4:0]    rd_write,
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

    // initial reset;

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