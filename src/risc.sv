`ifndef TOP_DEFINED
`define TOP_DEFINED

`include "src/extend.sv"
`include "src/regfile.v"
`include "src/mux.sv"

module risc #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    input               clk,
    input               rst,
    input  [DWIDTH-1:0] instr_mem,
    input  [DWIDTH-1:0] data_mem,
    output [AWIDTH-1:0] instr_addr,
    output [AWIDTH-1:0] data_addr
);

    reg [AWIDTH-1:0] pc_fetch, pc_decode, pc_exec;
    reg [AWIDTH-1:0] pc_next_decode, pc_next_exec, pc_next_mem, pc_next_write;
    reg [DWIDTH-1:0] rdata1_exec, rdata2_exec;
    reg [DWIDTH-1:0] imm_ext_exec;
    reg [DWIDTH-1:0] instr_decode;
    reg [DWIDTH-1:0] alu_result_mem;
    reg [DWIDTH-1:0] alu_result_write;
    reg [DWIDTH-1:0] write_data_mem;
    reg [DWIDTH-1:0] read_data_write;

    reg [4:0] rs1_exec, rs2_exec;
    reg [4:0] rd_exec, rd_mem, rd_write;

    reg [2:0] alu_ctrl_exec;

    reg [1:0] result_src_exec;
    reg [1:0] result_src_mem;
    reg [1:0] result_src_write;

    reg regwrite_exec;
    reg regwrite_mem;
    reg regwrite_write;
    reg jump_exec;
    reg branch_exec;
    reg alu_src_exec;
    reg mem_write_exec;
    reg mem_write_mem;

    
    wire [AWIDTH-1:0] pc_next_fetch = pc_fetch + 4;
    wire [DWIDTH-1:0] instr_fetch;
    wire [DWIDTH-1:0] rdata1_decode;
    wire [DWIDTH-1:0] rdata2_decode;
    wire [DWIDTH-1:0] imm_ext_decode;
    wire [DWIDTH-1:0] result_write;
    wire [DWIDTH-1:0] write_data_exec;
    wire [DWIDTH-1:0] src_a_exec;
    wire [DWIDTH-1:0] src_b_exec = alu_src_exec ? imm_ext_exec : write_data_exec;
    wire [DWIDTH-1:0] alu_result_exec;

    wire [6:0] opcode     = instr_decode[ 6: 0];
    wire [2:0] funct3     = instr_decode[14:12];
    wire [6:0] funct7     = instr_decode[31:25];
    wire [4:0] rs1_decode = instr_decode[19:15];
    wire [4:0] rs2_decode = instr_decode[24:20];
    wire [4:0] rd_decode  = instr_decode[11: 7];

    wire [1:0] imm_src_decode;
    wire [1:0] forward_a_exec;
    wire [1:0] forward_b_exec;
    wire [1:0] result_src_decode;
    wire [1:0] alu_ctrl_decode;
    
    wire pc_target_exec = pc_exec + imm_ext_exec;
    wire pc_src_exec = branch_exec & alu_zero_exec | jump_exec;
    wire stall_fetch, stall_decode;
    wire flush_decode, flush_exec, flush_mem;
    wire regwrite_decode;
    wire mem_write_decode;
    wire jump_decode;
    wire branch_decode;
    wire alu_src_decode;
    wire alu_zero_exec;
    
    assign instr_addr  = pc_fetch;
    assign instr_fetch = instr_mem;
    assign data_addr   = alu_result_mem;

    always @(posedge clk) begin
        if (!stall_fetch)
            pc_fetch <= pc_src_exec ? pc_target_exec : pc_next_fetch;
    end

    always @(posedge clk) begin
        
        if (!stall_decode) begin
            pc_decode      <= pc_fetch;
            pc_next_decode <= pc_next_fetch;
            instr_decode   <= instr_fetch;
        end
        else if (flush_decode) begin
            pc_decode      <= 'b0;
            pc_next_decode <= 'b0;
            instr_decode   <= 'b0;
        end

    end

    always @(posedge clk) begin
        
        if (flush_exec) begin
            regwrite_exec   <= 'b0;
            result_src_exec <= 'b0;
            mem_write_exec  <= 'b0;
            jump_exec       <= 'b0;
            branch_exec     <= 'b0;
            alu_ctrl_exec   <= 'b0;
            alu_src_exec    <= 'b0;

            rdata1_exec  <= 'b0;
            rdata2_exec  <= 'b0;
            pc_exec      <= 'b0;
            rs1_exec     <= 'b0;
            rs2_exec     <= 'b0;
            rd_exec      <= 'b0;
            imm_ext_exec <= 'b0;
        end
        else begin
            regwrite_exec   <= regwrite_decode;
            result_src_exec <= result_src_decode;
            mem_write_exec  <= mem_write_decode;
            jump_exec       <= jump_decode;
            branch_exec     <= branch_decode;
            alu_ctrl_exec   <= alu_ctrl_decode;
            alu_src_exec    <= alu_src_decode;

            rdata1_exec  <= rdata1_decode;
            rdata2_exec  <= rdata2_decode;
            pc_exec      <= pc_decode;
            rs1_exec     <= rs1_decode;
            rs2_exec     <= rs2_decode;
            rd_exec      <= rd_decode;
            imm_ext_exec <= imm_ext_decode;
            pc_next_exec <= pc_next_decode;
        end

    end

    always @(posedge clk) begin
        
        regwrite_mem   <= regwrite_exec;
        result_src_mem <= result_src_exec;
        mem_write_mem  <= mem_write_exec;

        alu_result_mem <= alu_result_exec;
        write_data_mem <= write_data_exec;
        rd_mem         <= rd_exec;
        pc_next_mem    <= pc_next_exec;

    end

    always @(posedge clk) begin
        
        regwrite_write <= regwrite_mem;
        result_src_write <= result_src_mem;

        alu_result_write <= alu_result_mem;
        read_data_write  <= data_mem;
        rd_write         <= rd_mem;
        pc_next_write    <= pc_next_mem;

    end

    extend ext_i (
        .instr  (instr_decode[31:7]),
        .immsrc (imm_src_decode),
        .immext (imm_ext_decode)
    );

    regfile #( .DWIDTH (DWIDTH) )
    reg_i (
        .clk (clk),
        .rst (rst),
        .wr  (regwrite_write),
        .ad1 (rs1_decode),
        .ad2 (rs2_decode),
        // .ad3 (),
        .rd  (rd_write),
        .data_in (result_write),
        .data1   (rdata1_decode),
        .data2   (rdata2_decode)
    );

    mux4 #( .WIDTH (DWIDTH) )
    src_a (
        .src1_i   (rdata1_exec),
        .src2_i   (result_write),
        .src3_i   (alu_result_mem),
        .select_i (forward_a_exec),
        .mux_out  (src_a_exec)
    );

    mux4 #( .WIDTH (DWIDTH) )
    wr_data (
        .src1_i   (rdata2_exec),
        .src2_i   (result_write),
        .src3_i   (alu_result_mem),
        .select_i (forward_b_exec),
        .mux_out  (write_data_exec)
    );

    mux4 #( .WIDTH (DWIDTH) )
    res_w (
        .src1_i   (alu_result_write),
        .src2_i   (read_data_write),
        .src3_i   (pc_next_write),
        .select_i (result_src_write),
        .mux_out  (result_write)
    );
    
endmodule
`endif