`ifndef TOP_DEFINED
`define TOP_DEFINED


`include "src/pc.v"
`include "src/pipereg_if_id.v"
`include "src/pipereg_id_exec.v"
`include "src/extend.sv"
`include "src/regfile.v"

module risc #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    input               clk,
    input               rst_n,
    input  [DWIDTH-1:0] instr_mem,
    input  [DWIDTH-1:0] data_mem,
    output [AWIDTH-1:0] instr_addr,
    output [AWIDTH-1:0] data_addr
);

    // Instruction Fetch connections
    wire [AWIDTH-1:0] if_pc;
    wire [AWIDTH-1:0] if_pc_next;
    wire [DWIDTH-1:0] if_inst;

    // Instruction Fetch control lines
    wire if_stall;

    // Instruction Decode connections
    wire [AWIDTH-1:0] id_pc;
    wire [AWIDTH-1:0] id_pc_next;
    wire [DWIDTH-1:0] id_inst;

    wire [DWIDTH-1:0] id_rdata1;
    wire [DWIDTH-1:0] id_rdata2;
    wire [DWIDTH-1:0] id_imm_ext;

    wire [ 6:0] id_op;
    wire [ 2:0] id_funct3;
    wire [ 6:0] id_funct7;
    wire [ 4:0] id_rs1;
    wire [ 4:0] id_rs2;
    wire [ 4:0] id_rd;
    wire [ 2:0] id_imm_src;
    wire [24:0] id_imm;

    // Instruction Decode control lines
    wire       id_regwrite;
    wire [1:0] id_result_src;
    wire       id_mem_write;
    wire [1:0] id_jump;
    wire       id_branch;
    wire       id_upper_imm;
    wire [3:0] id_alu_ctrl;
    wire       id_alu_src;

    wire id_stall;
    wire id_flush;

    // Execute connections
    wire [AWIDTH-1:0] ex_pc;
    wire [AWIDTH-1:0] ex_pc_next;

    wire [DWIDTH-1:0] ex_rdata1;
    wire [DWIDTH-1:0] ex_rdata2;
    wire [DWIDTH-1:0] ex_imm_ext;
    wire [DWIDTH-1:0] ex_write_data;

    wire [DWIDTH-1:0] ex_jump_selA;
    wire [DWIDTH-1:0] ex_jump_selB;
    wire [DWIDTH-1:0] ex_srcA_sel;
    wire [DWIDTH-1:0] ex_srcB_sel;

    wire [       4:0] ex_rs1;
    wire [       4:0] ex_rs2;
    wire [       4:0] ex_rd;

    // Execute control lines
    wire ex_flush;

    wire       ex_regwrite;
    wire [1:0] ex_result_src;
    wire       ex_mem_write;
    wire [1:0] ex_jump;
    wire       ex_branch;
    wire       ex_upper_imm;
    wire [3:0] ex_alu_ctrl;
    wire       ex_alu_src;
    wire       ex_pc_src;
    wire       ex_alu_zero;

    // Memory Access connections


    // Write Back connections


    // Wire assignments for indexed buses
    assign instr_addr = if_pc;
    assign if_inst    = instr_mem;

    assign id_op     = id_inst[ 6: 0];
    assign id_funct3 = id_inst[14:12];
    assign id_funct7 = id_inst[31:25];
    assign id_rs1    = id_inst[19:15];
    assign id_rs2    = id_inst[24:20];
    assign id_rd     = id_inst[11: 7];
    assign id_imm    = id_inst[31: 7];

    pc #(
        .AWIDTH (AWIDTH)
        )
    pc_i (
        .clk        (clk        ),
        .ld_i       (ex_pc_src  ),
        .cnt_en_n   (if_stall   ),
        .addr_i     (),
        .pc_o       (if_pc      ),
        .pc_next_o  (if_pc_next )
    );

    pipereg_if_id #(
        .AWIDTH (AWIDTH),
        .DWIDTH (DWIDTH)
        )
    reg_if_id (
        .clk            (clk        ),
        .rst_n          (rst_n      ),
        .stall_decode_n (id_stall   ),
        .flush_decode   (id_flush   ),
        .instr_fetch    (if_inst    ),
        .pc_fetch       (if_pc      ),
        .pc_next_fetch  (if_pc_next ),
        .instr_decode   (id_inst    ),
        .pc_decode      (id_pc      ),
        .pc_next_decode (id_pc_next )
    );

    regfile #(
        .DWIDTH (DWIDTH)
        )
    rf_int (
        .clk            (clk        ),
        .rst_n          (rst_n      ),
        .wr_i           (),
        .ad1_i          (id_rs1     ),
        .ad2_i          (id_rs2     ),
        .rd_i           (),
        .data_i         (),
        .data1_o        (id_rdata1  ),
        .data2_o        (id_rdata2  )
    );

    extend imm_ext_i (
        .instr      (id_imm     ),
        .immsrc     (id_imm_src ),
        .immext     (id_imm_ext )
    );

    pipereg_id_exec #(
        .AWIDTH (AWIDTH),
        .DWIDTH (DWIDTH)
        )
    reg_id_exec (
        .clk                (clk            ),
        .rst_n              (rst_n          ),
        .flush_exec         (ex_flush       ),
        .regwrite_decode    (id_regwrite    ),
        .result_src_decode  (id_result_src  ),
        .mem_write_decode   (id_mem_write   ),
        .jump_decode        (id_jump        ),
        .branch_decode      (id_branch      ),
        .upper_imm_decode   (id_upper_imm   ),
        .alu_ctrl_decode    (id_alu_ctrl    ),
        .alu_src_decode     (id_alu_src     ),
        .rdata1_decode      (id_rdata1      ),
        .rdata2_decode      (id_rdata2      ),
        .pc_decode          (id_pc          ),
        .rs1_decode         (id_rs1         ),
        .rs2_decode         (id_rs2         ),
        .rd_decode          (id_rd          ),
        .imm_ext_decode     (id_imm_ext     ),
        .pc_next_decode     (id_pc_next     ),
        .regwrite_exec      (ex_regwrite    ),
        .result_src_exec    (ex_result_src  ),
        .mem_write_exec     (ex_mem_write   ),
        .jump_exec          (ex_jump        ),
        .branch_exec        (ex_branch      ),
        .upper_imm_exec     (ex_upper_imm   ),
        .alu_ctrl_exec      (ex_alu_ctrl    ),
        .alu_src_exec       (ex_alu_src     ),
        .rdata1_exec        (ex_rdata1      ),
        .rdata2_exec        (ex_rdata2      ),
        .pc_exec            (ex_pc          ),
        .rs1_exec           (ex_rs1         ),
        .rs2_exec           (ex_rs2         ),
        .rd_exec            (ex_rd          ),
        .imm_ext_exec       (ex_imm_ext     ),
        .pc_next_exec       (ex_pc_next     )
    );


    
endmodule
`endif