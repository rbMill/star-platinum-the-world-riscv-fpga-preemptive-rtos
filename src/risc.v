`ifndef TOP_DEFINED
`define TOP_DEFINED

`include "src/extend.sv"
`include "src/regfile.v"

module risc #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    input clk,
    input rst,
    input inst_mem,
    output [AWIDTH-1:0] instr_addr
);

    reg [AWIDTH-1:0] pc_fetch, pc_decode, pc_exec, pc_mem, pc_write;
    reg [AWIDTH-1:0] pc_next_decode, pc_next_exec, pc_next_mem, pc_next_write;
    reg [DWIDTH-1:0] rdata1_exec, rdata2_exec;
    reg [DWIDTH-1:0] imm_ext_exec;
    reg [DWIDTH-1:0] instr_decode;

    reg [4:0] rs1_exec, rs2_exec, rd_exec;
    
    wire [AWIDTH-1:0] pc_next_fetch = pc_fetch + 4;
    wire [DWIDTH-1:0] instr_fetch;
    wire [DWIDTH-1:0] rdata1_decode;
    wire [DWIDTH-1:0] rdata2_decode;
    wire [DWIDTH-1:0] imm_ext_decode;
    wire [DWIDTH-1:0] result_write;
    wire [DWIDTH-1:0] write_data_exec;
    wire [DWIDTH-1:0] src_a_exec;
    wire [DWIDTH-1:0] src_b_exec;

    wire [4:0] rs1_decode = instr_decode[19:15];
    wire [4:0] rs2_decode = instr_decode[24:20];
    wire [4:0] rd_decode  = instr_decode[11: 7];
    wire [4:0] rd_write;

    wire [1:0] imm_src_decode;
    
    wire pc_target_exec = pc_exec + imm_ext_exec;
    wire pc_src_exec;
    wire stall_fetch, stall_decode;
    wire flush_decode, flush_exec, flush_mem;
    wire regwrite_write;


    assign instr_addr = pc_fetch;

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
            rdata1_exec <= 'b0;
            rdata2_exec <= 'b0;
            pc_exec  <= 'b0;
            rs1_exec <= 'b0;
            rs2_exec <= 'b0;
            rd_exec  <= 'b0;
            imm_ext_exec <= 'b0;
        end
        else begin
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

    extend ext_i (
        .instr  (instr_decode[31:7]),
        .immsrc (imm_src_decode),
        .immext (imm_ext_decode)
    );

    regfile reg_i (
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
    
endmodule
`endif