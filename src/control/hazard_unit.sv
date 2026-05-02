module hazard_unit (
    input   logic           if_done,
    input   logic           ex_fencei,
    input   logic           trap_pending,
    input   logic           trap_confirm,
    input   logic           trap_trig,
    input   logic           mret_trig,
    input   logic           alu_done,
    input   logic           mm_memload,
    input   logic           mm_memstore,
    input   logic           mm_done,
    input   logic           misalign_load,
    input   logic           misalign_store,
    input   logic           invalid_csr_write,
    input   logic           ex_pc_src,
    output  logic           if_stall,
    output  logic           id_stall,
    output  logic           ex_stall,
    output  logic           mm_stall,
    output  logic           wb_stall,
    output  logic           id_flush,
    output  logic           ex_flush,
    output  logic           mm_flush
);


    always_comb begin : fetch_stall_update
        if_stall = ~if_done | ~mm_done | ~alu_done | (trap_pending & ~trap_confirm);
    end


    always_comb begin : decode_stall_update
        id_stall = ~if_done | ~mm_done | ~alu_done | (trap_pending & ~trap_confirm);
    end


    always_comb begin : execute_stall_update
        ex_stall = ~if_done | ~mm_done | ~alu_done | (trap_pending & ~trap_confirm);
    end


    always_comb begin : memory_stall_update
        mm_stall = ~if_done | ~mm_done | ~alu_done | (trap_pending & ~trap_confirm);
    end


    always_comb begin : writeback_stall_update
        wb_stall = ~if_done | ~mm_done | ~alu_done | (trap_pending & ~trap_confirm);
    end


    always_comb begin : id_flush_update
        id_flush = ex_pc_src | trap_trig | mret_trig | ex_fencei;
    end


    always_comb begin : ex_flush_update
        ex_flush = ex_pc_src | trap_trig | mret_trig | ex_fencei;
    end


    always_comb begin : mm_flush_udpate
        mm_flush = trap_trig;
    end

    
endmodule