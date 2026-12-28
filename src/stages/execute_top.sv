module execute_top (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           mm_flush,
    input   logic   [63:0]  mm_result,
    input   logic   [63:0]  wb_result,
    input   logic           fp_disabled,
    input   logic           mm_done,
    input   logic   [ 2:0]  rm_csr,
    input   logic   [ 1:0]  ex_fwd_sel1,
    input   logic   [ 1:0]  ex_fwd_sel2,
    input   logic   [ 1:0]  ex_fwd_sel3,
    // input   logic           ex_fp_mode_rs1,
    // input   logic           ex_fp_mode_rs2,
    input   logic           ex_jalr,
    input   logic           ex_valid,
    input   logic           ex_int_store,
    input   logic           ex_fp_store,
    input   logic           ex_memstore,
    input   logic           ex_memload,
    input   logic   [ 2:0]  ex_memsize,
    input   logic           ex_jump,
    input   logic           ex_branch,
    input   logic   [ 1:0]  ex_alu_imm,
    input   logic   [ 2:0]  ex_rm,
    input   logic   [31:0]  ex_pc,
    input   logic   [31:0]  ex_pc_next,
    input   logic   [ 4:0]  ex_return_addr,
    input   logic   [ 1:0]  ex_alu_group,
    input   logic   [ 4:0]  ex_alu_ctrl,
    input   logic   [ 1:0]  ex_result_src,
    input   logic   [ 1:0]  ex_upper_imm,
    input   logic   [63:0]  ex_read_data1,
    input   logic   [63:0]  ex_read_data2,
    input   logic   [63:0]  ex_read_data3,
    input   logic   [63:0]  ex_imm_ext,
    output  logic           ex_pc_src,
    output  logic   [31:0]  ex_pc_target,
    output  logic   [63:0]  ex_alu_result,
    output  logic   [31:0]  ex_csr_in,
    output  logic   [63:0]  ex_fwd_rs2,
    output  logic   [ 4:0]  fpu_flags,
    output  logic           alu_done,
    output  logic           mm_valid,
    output  logic           mm_int_store,
    output  logic           mm_fp_store,
    output  logic           mm_memstore,
    output  logic           mm_memload,
    output  logic   [ 1:0]  mm_result_src,
    output  logic   [31:0]  mm_pc,
    output  logic   [31:0]  mm_pc_next,
    output  logic   [ 4:0]  mm_return_addr,
    output  logic   [63:0]  mm_alu_result
);

    /* verilator hier_block */ 

    logic [63:0]    ex_fwd_rs1;
    logic [63:0]    ex_fwd_rs3;

    logic [63:0]    ex_fwd_op1;
    logic [63:0]    ex_fwd_op2;

    logic [31:0]    fwd_pc_op;
    logic [31:0]    pc_target;

    logic           mem_dependency;


    alu_top alu (
        .clk        (clock),
        .rst_n      (reset_n),
        .fpdisable_i(1'b0),              // the trap handler stops these instructions
        .valid_i    (mm_done | ~mem_dependency),
        .ack_i      (~mm_stall),
        .opa_i      (ex_fwd_op1),
        .opb_i      (ex_fwd_op2),
        .opc_i      (ex_fwd_rs3),
        .opgroup_i  (ex_alu_group),
        .ctrl_i     (ex_alu_ctrl),
        .rm_i       (ex_rm),
        .drm_i      (rm_csr),
        .out_o      (ex_alu_result),
        .flags_o    (fpu_flags),
        .valid_o    (alu_done)
    );


    execute_obuffer buffer  (.*);

    
    mux4 #(
        .DATA_WIDTH (64)
    ) fwd_rs1 (
        .sel        (ex_fwd_sel1),
        .src0       (ex_read_data1),
        .src1       (mm_result),
        .src2       (wb_result),
        .src3       (),
        .mux_out    (ex_fwd_rs1)
    );


    mux4 #(
        .DATA_WIDTH (64)
    ) fwd_rs2 (
        .sel        (ex_fwd_sel2),
        .src0       (ex_read_data2),
        .src1       (mm_result),
        .src2       (wb_result),
        .src3       (),
        .mux_out    (ex_fwd_rs2)
    );


    mux4 #(
        .DATA_WIDTH (64)
    ) fwd_rs3 (
        .sel        (ex_fwd_sel3),
        .src0       (ex_read_data3),
        .src1       (mm_result),
        .src2       (wb_result),
        .src3       (),
        .mux_out    (ex_fwd_rs3)
    );


    mux4 #(
        .DATA_WIDTH (64)
    ) fwd_op1 (
        .sel    (ex_upper_imm),
        .src0   (ex_fwd_rs1),
        .src1   ({32'b0, ex_pc}),
        .src2   (64'b0),
        .src3   (ex_imm_ext),
        .mux_out(ex_fwd_op1)
    );


    mux4 #(
        .DATA_WIDTH (64)
    ) fwd_op2 (
        .sel    (ex_alu_imm),
        .src0   (ex_fwd_rs2),
        .src1   (ex_imm_ext),
        .src2   (64'b0),
        .src3   (),
        .mux_out(ex_fwd_op2)
    );


    mux2 fwd_pc_mux (
        .sel        (ex_jalr),
        .src0       (ex_pc),
        .src1       (ex_fwd_rs1[31:0]),
        .mux_out    (fwd_pc_op)
    );


    assign mem_dependency = (mm_memload | (mm_memstore & mm_int_store)) &     // the second part is sc.w
                            ((ex_fwd_sel1 == 2'b01) | (ex_fwd_sel2 == 2'b01) | (ex_fwd_sel3 == 2'b01));
    assign pc_target = fwd_pc_op + ex_imm_ext[31:0];
    assign ex_pc_target = {pc_target[31:1], 1'b0};
    assign ex_pc_src = ex_jump | (ex_branch & |ex_alu_result);
    assign ex_csr_in = ex_fwd_op1;
    
    
endmodule