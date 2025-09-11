`ifndef TOP_DEFINED
`define TOP_DEFINED

`include "src/pc.v"
`include "src/pipereg_if_id.v"
`include "src/control.v"
`include "src/extend.v"
`include "src/regfile.v"
`include "src/pipereg_id_exec.v"
`include "src/mux4_1.v"
`include "src/mux2_1.v"
`include "src/alu.v"
`include "src/pipereg_exec_mem.v"
`include "src/pipereg_mem_write.v"

module risc #(
    parameter AWIDTH = 32,
    parameter DWIDTH = 32
) (
    input               clk,
    input               rst_n,
    input  [DWIDTH-1:0] instr_mem_i,
    input  [DWIDTH-1:0] data_mem_i,
    output [       2:0] data_mem_ld_store_o,
    output [AWIDTH-1:0] instr_addr_o,
    output [AWIDTH-1:0] data_mem_addr_o,
    output [DWIDTH-1:0] data_mem_data_o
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
    wire [2:0] id_ld_store;
    wire [1:0] id_jump;
    wire [1:0] id_branch;
    wire       id_upper_imm;
    wire [3:0] id_alu_ctrl;
    wire       id_alu_src;

    wire id_stall;
    wire id_flush;

    // Execute connections
    wire [AWIDTH-1:0] ex_pc;
    wire [AWIDTH-1:0] ex_pc_next;
    wire [AWIDTH-1:0] ex_pc_target;

    wire [DWIDTH-1:0] ex_rdata1;
    wire [DWIDTH-1:0] ex_rdata2;
    wire [DWIDTH-1:0] ex_imm_ext;
    wire [DWIDTH-1:0] ex_write_data;
    wire [DWIDTH-1:0] ex_alu_result;

    wire [DWIDTH-1:0] ex_jump_selA;
    wire [DWIDTH-1:0] ex_jump_selPC;
    wire [DWIDTH-1:0] ex_srcA_sel;
    wire [DWIDTH-1:0] ex_srcB_sel;

    wire [       4:0] ex_rs1;
    wire [       4:0] ex_rs2;
    wire [       4:0] ex_rd;

    // Execute control lines
    wire       ex_flush;
    wire [1:0] ex_forward_a;
    wire [1:0] ex_forward_b;

    wire       ex_regwrite;
    wire [1:0] ex_result_src;
    wire       ex_mem_write;
    wire [2:0] ex_ld_store;
    wire [1:0] ex_jump;
    wire [1:0] ex_branch;
    wire       ex_upper_imm;
    wire [3:0] ex_alu_ctrl;
    wire       ex_alu_src;
    wire       ex_pc_src;
    wire       ex_alu_zero;
    wire       ex_pc_sel;

    // Memory Access connections
    wire [AWIDTH-1:0] mem_pc_next;

    wire [DWIDTH-1:0] mem_alu_result;
    wire [DWIDTH-1:0] mem_write_data;
    wire [DWIDTH-1:0] mem_read_data;
    wire [       4:0] mem_rd;

    // Memory Access control lines
    wire mem_flush;

    wire       mem_regwrite;
    wire [1:0] mem_result_src;
    wire       mem_write_mem;
    wire [2:0] mem_ld_store;


    // Write Back connections
    wire [AWIDTH-1:0] wb_pc_next;

    wire [DWIDTH-1:0] wb_alu_result;
    wire [DWIDTH-1:0] wb_read_data;
    wire [DWIDTH-1:0] wb_result;

    wire [4:0] wb_rd;

    // Write Back control lines
    wire       wb_regwrite;
    wire [1:0] wb_result_src;
    
    wire wb_flush;

    // Wire assignments for indexed buses
    assign instr_addr_o = if_pc;
    assign if_inst      = instr_mem_i;

    assign id_op     = id_inst[ 6: 0];
    assign id_funct3 = id_inst[14:12];
    assign id_funct7 = id_inst[31:25];
    assign id_rs1    = id_inst[19:15];
    assign id_rs2    = id_inst[24:20];
    assign id_rd     = id_inst[11: 7];
    assign id_imm    = id_inst[31: 7];

    assign ex_pc_sel    = ex_upper_imm;
    assign ex_pc_src    = ex_jump[1] | ex_branch[1] & ex_alu_zero;
    assign ex_pc_target = ex_jump_selPC + ex_imm_ext;

    assign data_mem_ld_store_o = mem_ld_store;
    assign data_mem_addr_o     = mem_alu_result;
    assign data_mem_data_o     = mem_write_data;
    assign mem_read_data       = data_mem_i;

    pc #(
        .AWIDTH (AWIDTH)
    )
    pc_i (
        .clk        (clk            ),
        .ld_i       (ex_pc_src      ),
        .cnt_en_n   (if_stall       ),
        .addr_i     (ex_pc_target   ),
        .pc_o       (if_pc          ),
        .pc_next_o  (if_pc_next     )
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

    control_unit cu_i (
        .op             (id_op          ),
        .funct3         (id_funct3      ),
        .funct7         (id_funct7      ),
        .regwrite       (id_regwrite    ),
        .result_src     (id_result_src  ),
        .mem_write      (id_mem_write   ),
        .load_store     (id_ld_store    ),
        .jump           (id_jump        ),
        .branch         (id_branch      ),
        .upper_imm      (id_upper_imm   ),
        .alu_ctrl       (id_alu_ctrl    ),
        .alu_src        (id_alu_src     ),
        .imm_src        (id_imm_src     )
    );

    regfile #(
        .DWIDTH (DWIDTH)
    )
    rf_int (
        .clk            (clk        ),
        .rst_n          (rst_n      ),
        .wr_i           (wb_regwrite),
        .ad1_i          (id_rs1     ),
        .ad2_i          (id_rs2     ),
        .rd_i           (wb_rd      ),
        .data_i         (wb_result  ),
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
        .load_store_decode  (id_ld_store    ),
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
        .load_store_exec    (ex_ld_store    ),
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

    mux2 #(
        .WIDTH (DWIDTH)
    )
    mux_j_sel_a (
        .src1_i     (ex_rdata1      ),
        .src2_i     (ex_pc          ),
        .select_i   (ex_pc_sel      ),
        .mux_out    (ex_jump_selA   )
    );

    mux4 #(
        .WIDTH (DWIDTH)
    )
    mux_alu_src_a (
        .src1_i     (ex_jump_selA   ),
        .src2_i     (wb_result      ),
        .src3_i     (mem_alu_result ),
        .src4_i     ('b0            ),
        .select_i   (ex_forward_a   ),
        .mux_out    (ex_srcA_sel    )
    );

    mux4 #(
        .WIDTH (DWIDTH)
    )
    mux_alu_wd (
        .src1_i     (ex_rdata2      ),
        .src2_i     (wb_result      ),
        .src3_i     (mem_alu_result ),
        .src4_i     ('b0            ),
        .select_i   (ex_forward_b   ),
        .mux_out    (ex_write_data  )
    );

    mux2 #(
        .WIDTH (DWIDTH)
    )
    mux_alu_src_b (
        .src1_i     (ex_write_data  ),
        .src2_i     (ex_imm_ext     ),
        .select_i   (ex_alu_src     ),
        .mux_out    (ex_srcB_sel    )
    );

    alu #(
        .DWIDTH (DWIDTH)
    )
    alu_i (
        .alu_ctrl_i (ex_alu_ctrl    ),
        .branch_n_i (ex_branch[0]   ),
        .srcA_i     (ex_srcA_sel    ),
        .srcB_i     (ex_srcB_sel    ),
        .zero_o     (ex_alu_zero    ),
        .alu_out    (ex_alu_result  )
    );

    mux2 #(
        .WIDTH (DWIDTH)
    )
    mux_j_sel_pc (
        .src1_i     (ex_pc          ),
        .src2_i     (ex_rdata1      ),
        .select_i   (ex_jump[0]     ),
        .mux_out    (ex_jump_selPC  )
    );

    pipereg_exec_mem #(
        .AWIDTH (AWIDTH),
        .DWIDTH (DWIDTH)
    )
    reg_exec_mem (
        .clk                (clk            ),
        .rst_n              (rst_n          ),
        .flush_mem          (mem_flush      ),
        .regwrite_exec      (ex_regwrite    ),
        .result_src_exec    (ex_result_src  ),
        .mem_write_exec     (ex_mem_write   ),
        .load_store_exec    (ex_ld_store    ),
        .alu_result_exec    (ex_alu_result  ),
        .write_data_exec    (ex_write_data  ),
        .rd_exec            (ex_rd          ),
        .pc_next_exec       (ex_pc_next     ),
        .regwrite_mem       (mem_regwrite   ),
        .result_src_mem     (mem_result_src ),
        .mem_write_mem      (mem_write_mem  ),
        .load_store_mem     (mem_ld_store   ),
        .alu_result_mem     (mem_alu_result ),
        .write_data_mem     (mem_write_data ),
        .rd_mem             (mem_rd         ),
        .pc_next_mem        (mem_pc_next    )
    );

    pipereg_mem_write #(
        .AWIDTH (AWIDTH),
        .DWIDTH (DWIDTH)
    )
    reg_mem_wb (
        .clk                (clk            ),
        .rst_n              (rst_n          ),
        .flush_write        (wb_flush       ),
        .regwrite_mem       (mem_regwrite   ),
        .result_src_mem     (mem_result_src ),
        .alu_result_mem     (mem_alu_result ),
        .read_data_mem      (mem_read_data  ),
        .rd_mem             (mem_rd         ),
        .pc_next_mem        (mem_pc_next    ),
        .regwrite_write     (wb_regwrite    ),
        .result_src_write   (wb_result_src  ),
        .alu_result_write   (wb_alu_result  ),
        .read_data_write    (wb_read_data   ),
        .rd_write           (wb_rd          ),
        .pc_next_write      (wb_pc_next     )
    );

    mux4 #(
        .WIDTH (DWIDTH)
    )
    mux_res_sel (
        .src1_i     (wb_alu_result  ),
        .src2_i     (wb_read_data   ),
        .src3_i     (wb_pc_next     ),
        .src4_i     ('b0            ),
        .select_i   (wb_result_src  ),
        .mux_out    (wb_result      )
    );
    
endmodule
`endif