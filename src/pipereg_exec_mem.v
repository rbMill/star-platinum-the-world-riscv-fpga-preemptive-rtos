module pipereg_exec_mem #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    // Register Control Signals
    input               clk,
    input               rst_n,
    input               flush_mem,

    // Control Unit Signals
    input               regwrite_exec,
    output reg          regwrite_mem,

    input       [1:0]   result_src_exec,
    output reg  [1:0]   result_src_mem,

    input               mem_write_exec,
    output reg          mem_write_mem,

    // Data and Address
    input       [DWIDTH-1:0]    alu_result_exec,
    output reg  [DWIDTH-1:0]    alu_result_mem,

    input       [DWIDTH-1:0]    write_data_exec,
    output reg  [DWIDTH-1:0]    write_data_mem,
    
    input       [       4:0]    rd_exec,
    output reg  [       4:0]    rd_mem,

    input       [AWIDTH-1:0]    pc_next_exec,
    output reg  [AWIDTH-1:0]    pc_next_mem
);
    
    task reset;
    begin
        regwrite_mem    <= 0;
        result_src_mem  <= 0;
        mem_write_mem   <= 0;
        alu_result_mem  <= 0;
        write_data_mem  <= 0;
        rd_mem          <= 0;
        pc_next_mem     <= 0;
    end
    endtask

    initial reset;

    always @(posedge clk) begin

        if (!rst_n || flush_mem) reset;

        else begin
            regwrite_mem    <= regwrite_exec;
            result_src_mem  <= result_src_exec;
            mem_write_mem   <= mem_write_exec;
            alu_result_mem  <= alu_result_exec;
            write_data_mem  <= write_data_exec;
            rd_mem          <= rd_exec;
            pc_next_mem     <= pc_next_exec;
        end
    end

endmodule   