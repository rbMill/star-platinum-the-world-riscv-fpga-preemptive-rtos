module decode_top (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           ex_stall,
    input   logic           ex_flush,
    input   logic           wb_int_store,
    input   logic           wb_fp_store,
    input   logic   [ 4:0]  wb_return_addr,
    input   logic   [63:0]  wb_result,
    input   logic           id_valid,
    input   logic   [31:0]  id_instr,
    input   logic   [31:0]  id_pc,
    input   logic   [31:0]  id_pc_next,
    output  logic           invalid_instr,
    output  logic           ecall_trig,
    output  logic           ebreak_trig,
    output  logic           mret_trig,
    output  logic           ex_fp_mode_rs1,
    output  logic           ex_fp_mode_rs2,
    output  logic   [ 2:0]  ex_atomic_op,
    output  logic           ex_atomic,
    output  logic           ex_jalr,
    output  logic           ex_valid,
    output  logic           ex_int_store,
    output  logic           ex_fp_store,
    output  logic           ex_memstore,
    output  logic           ex_memload,
    output  logic   [ 2:0]  ex_memsize,
    output  logic           ex_branch,
    output  logic           ex_jump,
    output  logic           ex_fence,
    output  logic           ex_fencei,
    output  logic   [ 1:0]  ex_alu_imm,
    output  logic   [ 1:0]  ex_alu_group,
    output  logic   [ 4:0]  ex_alu_ctrl,
    output  logic   [ 1:0]  ex_result_src,
    output  logic   [ 1:0]  ex_upper_imm,
    output  logic   [ 2:0]  ex_rm,
    output  logic           ex_csr_active,
    output  logic   [ 1:0]  ex_csr_op,
    output  logic   [11:0]  ex_csr_addr,
    output  logic   [ 4:0]  ex_read_addr1,
    output  logic   [ 4:0]  ex_read_addr2,
    output  logic   [ 4:0]  ex_read_addr3,
    output  logic   [ 4:0]  ex_return_addr,
    output  logic   [31:0]  ex_pc,
    output  logic   [31:0]  ex_pc_next,
    output  logic   [31:0]  ex_instr,
    output  logic   [63:0]  ex_imm_ext,
    output  logic   [63:0]  ex_read_data1,
    output  logic   [63:0]  ex_read_data2,
    output  logic   [63:0]  ex_read_data3
);

    /* verilator hier_block */ 

    logic [6:0] opcode;
    logic [1:0] fmt;
    logic [4:0] rs2;

    logic [1:0] funct2;
    logic [2:0] funct3;
    logic [4:0] funct5;
    logic [6:0] funct7;

    logic [3:0] fence_pred;
    logic [3:0] fence_succ;

    logic [11:0] system_imm;

    logic [2:0] imm_src;
    logic       id_invalid_instr;
    logic       id_fp_mode_rs1;
    logic       id_fp_mode_rs2;
    logic [2:0] id_atomic_op;
    logic       id_atomic;
    logic       id_jalr;
    logic       id_int_store;
    logic       id_fp_store;
    logic       id_memstore;
    logic       id_memload;
    logic [2:0] id_memsize;
    logic       id_branch;
    logic       id_jump;
    logic       id_fence;
    logic       id_fencei;
    logic [1:0] id_alu_imm;
    logic [1:0] id_alu_group;
    logic [4:0] id_alu_ctrl;
    logic [1:0] id_result_src;
    logic [1:0] id_upper_imm;
    logic       id_ecall_trig;
    logic       id_ebreak_trig;
    logic       id_mret_trig;

    logic [ 2:0] id_rm;
    logic        id_csr_active;
    logic [ 1:0] id_csr_op;
    logic [11:0] id_csr_addr;
    logic [ 4:0] id_return_addr;

    logic [ 4:0] id_read_addr1;
    logic [ 4:0] id_read_addr2;
    logic [ 4:0] id_read_addr3;

    logic [63:0] int_read_data1;
    logic [63:0] int_read_data2;
    logic [63:0] fp_read_data1;
    logic [63:0] fp_read_data2;

    logic [63:0] id_imm_ext;
    logic [63:0] id_read_data1;
    logic [63:0] id_read_data2;
    logic [63:0] id_read_data3;


    control ctrl (.*);

    decode_obuffer buffer (.*);

    splitter split  (.*);

    regfile #(
        .DATA_WIDTH (32),
        .PAD_WIDTH  (32),
        .COUNT      (32),
        .INT_MODE   (1)
    ) int_regfile (
        .*,
        .write_enable   (wb_int_store),
        .write_data     (wb_result),
        .read_addr1     (id_read_addr1),
        .read_addr2     (id_read_addr2),
        .read_addr3     (),
        .read_data1     (int_read_data1),
        .read_data2     (int_read_data2),
        .read_data3     (),
        .return_addr    (wb_return_addr)
    );

    regfile #(
        .DATA_WIDTH (64),
        .PAD_WIDTH  (0),
        .COUNT      (32),
        .INT_MODE   (0)
    ) fp_regfile (
        .*,
        .write_enable   (wb_fp_store),
        .write_data     (wb_result),
        .read_addr1     (id_read_addr1),
        .read_addr2     (id_read_addr2),
        .read_addr3     (id_read_addr3),
        .read_data1     (fp_read_data1),
        .read_data2     (fp_read_data2),
        .read_data3     (id_read_data3),
        .return_addr    (wb_return_addr)
    );

    mux2 #(
        .DATA_WIDTH (64)
    ) rd1 (
        .sel    (id_fp_mode_rs1),
        .src0   (int_read_data1),
        .src1   (fp_read_data1),
        .mux_out(id_read_data1)
    );

    mux2 #(
        .DATA_WIDTH (64)
    ) rd2 (
        .sel    (id_fp_mode_rs2),
        .src0   (int_read_data2),
        .src1   (fp_read_data2),
        .mux_out(id_read_data2)
    );

    extend  ext (.*);
    
endmodule