module execute_obuffer (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           ex_int_store,
    input   logic           ex_fp_store,
    input   logic           ex_memstore,
    input   logic           ex_memload,
    input   logic   [ 1:0]  ex_result_src,
    input   logic   [31:0]  ex_pc,
    input   logic   [31:0]  ex_pc_next,
    input   logic   [ 4:0]  ex_return_addr,
    input   logic   [63:0]  ex_alu_result,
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


    always_ff @( posedge clock ) begin : int_store_update
        if (~reset_n)
            mm_int_store <= 1'b0;
        else if (~mm_stall)
            mm_int_store <= ex_int_store;
    end


    always_ff @( posedge clock ) begin : fp_store_update
        if (~reset_n)
            mm_fp_store <= 1'b0;
        else if (~mm_stall)
            mm_fp_store <= ex_fp_store;
    end


    always_ff @( posedge clock ) begin : memstore_update
        if (~reset_n)
            mm_memstore <= 1'b0;
        else if (~mm_stall)
            mm_memstore <= ex_memstore;
    end


    always_ff @( posedge clock ) begin : memload_update
        if (~reset_n)
            mm_memload <= 1'b0;
        else if (~mm_stall)
            mm_memload <= ex_memload;
    end


    always_ff @( posedge clock ) begin : result_src_update
        if (~reset_n)
            mm_result_src <= 2'b0;
        else if (~mm_stall)
            mm_result_src <= ex_result_src;
    end


    always_ff @( posedge clock ) begin : pc_update
        if (~reset_n)
            mm_pc <= 32'b0;
        else if (~mm_stall)
            mm_pc <= ex_pc;
    end


    always_ff @( posedge clock ) begin : pc_next_update
        if (~reset_n)
            mm_pc_next <= 32'b0;
        else if (~mm_stall)
            mm_pc_next <= ex_pc_next;
    end


    always_ff @( posedge clock ) begin : return_addr_update
        if (~reset_n)
            mm_return_addr <= 5'b0;
        else if (~mm_stall)
            mm_return_addr <= ex_return_addr;
    end


    always_ff @( posedge clock ) begin : alu_result_update
        if (~reset_n)
            mm_alu_result <= 64'b0;
        else if (~mm_stall)
            mm_alu_result <= ex_alu_result;
    end

    
endmodule