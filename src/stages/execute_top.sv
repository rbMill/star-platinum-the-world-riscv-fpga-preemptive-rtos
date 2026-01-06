module execute_top (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic   [63:0]  mm_result,
    input   logic   [63:0]  wb_result,
    input   logic   [ 1:0]  ex_fwd_sel1,
    input   logic   [ 1:0]  ex_fwd_sel2,
    input   logic           ex_fp_mode,
    input   logic           ex_jalr,
    input   logic           ex_int_store,
    input   logic           ex_fp_store,
    input   logic           ex_memstore,
    input   logic           ex_memload,
    input   logic   [ 2:0]  ex_memsize,
    input   logic           ex_jump,
    input   logic           ex_branch,
    input   logic           ex_alu_imm,
    input   logic   [31:0]  ex_pc,
    input   logic   [31:0]  ex_pc_next,
    input   logic   [ 3:0]  ex_alu_block,
    input   logic   [ 2:0]  ex_alu_ctrl,
    input   logic   [ 1:0]  ex_result_src,
    input   logic           ex_upper_imm,
    input   logic   [63:0]  ex_read_data1,
    input   logic   [63:0]  ex_read_data2,
    input   logic   [63:0]  ex_read_data3,
    input   logic   [63:0]  ex_imm_ext,
    output  logic           ex_pc_src,
    output  logic   [31:0]  ex_pc_target,
    output  logic   [ 4:0]  ex_return_addr,
    output  logic   [63:0]  ex_alu_result,
    output  logic   [63:0]  ex_fwd_op2,
    output  logic           mm_int_store,
    output  logic           mm_fp_store,
    output  logic           mm_memstore,
    output  logic           mm_memload,
    output  logic   [ 1:0]  mm_result_src,
    output  logic   [31:0]  mm_pc_next,
    output  logic   [ 4:0]  mm_return_addr,
    output  logic   [63:0]  mm_alu_result
);


    logic [63:0]    ex_fwd_op1;


    logic [31:0]    fwd_pc_op;


    execute_obuffer buffer  (.*);

    
    mux4 #(
        .DATA_WIDTH (64)
    ) fwd_mux1 (
        .sel        (ex_fwd_sel1),
        .src0       (ex_read_data1),
        .src1       (mm_result),
        .src2       (wb_result),
        .src3       (),
        .mux_out    (ex_fwd_op1)
    );


    mux4 #(
        .DATA_WIDTH (64)
    ) fwd_mux2 (
        .sel        (ex_fwd_sel2),
        .src0       (ex_read_data2),
        .src1       (mm_result),
        .src2       (wb_result),
        .src3       (),
        .mux_out    (ex_fwd_op2)
    );


    mux2 fwd_pc_mux (
        .sel        (ex_jalr),
        .src0       (ex_pc),
        .src1       (ex_fwd_op1[31:0]),
        .mux_out    (fwd_pc_op)
    );

    assign ex_pc_target = fwd_pc_op + ex_imm_ext[31:0];

    assign ex_pc_src = ex_jump | (ex_branch & |ex_alu_result);
    
endmodule