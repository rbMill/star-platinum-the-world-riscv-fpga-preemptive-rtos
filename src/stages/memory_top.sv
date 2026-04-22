module memory_top (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           wb_stall,
    input   logic           mm_valid,
    input   logic           mm_int_store,
    input   logic           mm_fp_store,
    input   logic           mm_memload,
    input   logic           mm_memstore,
    input   logic   [31:0]  mm_pc_next,
    input   logic   [31:0]  mm_csr_out,
    input   logic   [ 4:0]  mm_return_addr,
    input   logic   [ 1:0]  mm_result_src,
    input   logic   [63:0]  mm_alu_result,
    input   logic   [63:0]  mm_data,
    output  logic   [63:0]  mm_result,
    output  logic           wb_valid,
    output  logic           wb_int_store,
    output  logic           wb_fp_store,
    output  logic   [31:0]  wb_pc_next,
    output  logic   [31:0]  wb_csr_out,
    output  logic   [ 4:0]  wb_return_addr,
    output  logic   [ 1:0]  wb_result_src,
    output  logic   [63:0]  wb_alu_result,
    output  logic   [63:0]  wb_data
);

    /* verilator hier_block */ 

    memory_obuffer  buffer (.*);

    mux4    #(
        .DATA_WIDTH (64)
    ) mm_result_mux (
        .sel    (mm_result_src),
        .src0   (mm_alu_result),
        .src1   (mm_data),
        .src2   ({32'b0, mm_pc_next}),
        .src3   ({32'b0, mm_csr_out}),
        .mux_out(mm_result)
    );
    
endmodule