module memory_obuffer (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           wb_stall,
    input   logic           mm_int_store,
    input   logic           mm_fp_store,
    input   logic   [31:0]  mm_pc_next,
    input   logic   [31:0]  mm_csr_out,
    input   logic   [ 4:0]  mm_return_addr,
    input   logic   [ 1:0]  mm_result_src,
    input   logic   [63:0]  mm_alu_result,
    input   logic   [63:0]  mm_data,
    input   logic           mm_valid,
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

    always_ff @( posedge clock ) begin : valid_signal
        if (~reset_n)
            wb_valid <= 1'b0;
        else if (wb_stall) begin
            wb_valid <= wb_valid;
        end
        else begin
            wb_valid <= mm_valid;
        end
    end

    always_ff @( posedge clock ) begin : int_store_update
        if (~reset_n)
            wb_int_store <= 1'b0;
        else if (~wb_stall)
            wb_int_store <= mm_int_store;
    end


    always_ff @( posedge clock ) begin : fp_store_update
        if (~reset_n)
            wb_fp_store <= 1'b0;
        else if (~wb_stall)
            wb_fp_store <= mm_fp_store;
    end


    always_ff @( posedge clock ) begin : pc_next_update
        if (~reset_n)
            wb_pc_next <= 32'b0;
        else if (~wb_stall)
            wb_pc_next <= mm_pc_next;
    end


    always_ff @( posedge clock ) begin : csr_out_update
        if (~reset_n)
            wb_csr_out <= 32'b0;
        else if (~wb_stall)
            wb_csr_out <= mm_csr_out;
    end


    always_ff @( posedge clock ) begin : return_addr_update
        if (~reset_n)
            wb_return_addr <= 5'b0;
        else if (~wb_stall)
            wb_return_addr <= mm_return_addr;
    end


    always_ff @( posedge clock ) begin : result_src_update
        if (~reset_n)
            wb_result_src <= 2'b0;
        else if (~wb_stall)
            wb_result_src <= mm_result_src;
    end


    always_ff @( posedge clock ) begin : alu_result_update
        if (~reset_n)
            wb_alu_result <= 64'b0;
        else if (~wb_stall)
            wb_alu_result <= mm_alu_result;
    end


    always_ff @( posedge clock ) begin : mem_data_update
        if (~reset_n)
            wb_data <= 64'b0;
        else if (~wb_stall)
            wb_data <= mm_data;
    end

    
endmodule