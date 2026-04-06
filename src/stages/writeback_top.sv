module write_top(
    input   logic   [ 1:0]  wb_result_src,
    input   logic   [63:0]  wb_alu_result,
    input   logic   [63:0]  wb_data,
    input   logic   [31:0]  wb_pc_next,
    input   logic   [31:0]  wb_csr_out,
    output  logic   [63:0]  wb_result
);

    /* verilator hier_block */

    mux4    #(
        .DATA_WIDTH (64)
    ) result_mux (
        .sel        (wb_result_src),
        .src0       (wb_alu_result),
        .src1       (wb_data),
        .src2       ({32'b0, wb_pc_next}),
        .src3       ({32'b0, wb_csr_out}),
        .mux_out    (wb_result)
    );
    
endmodule