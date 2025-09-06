module pipereg_exec_mem #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    input                       clk,
    input                       rst_n,
    input                       flush_mem,
    input                       regwrite_exec,
    input       [       1:0]    result_src_exec,
    input                       mem_write_exec,
    input       [       2:0]    load_store_exec,
    input       [DWIDTH-1:0]    alu_result_exec,
    input       [DWIDTH-1:0]    write_data_exec,
    input       [       4:0]    rd_exec,
    input       [AWIDTH-1:0]    pc_next_exec,
    output reg                  regwrite_mem,
    output reg  [       1:0]    result_src_mem,
    output reg                  mem_write_mem,
    output reg  [       2:0]    load_store_mem,
    output reg  [DWIDTH-1:0]    alu_result_mem,
    output reg  [DWIDTH-1:0]    write_data_mem,
    output reg  [       4:0]    rd_mem,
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