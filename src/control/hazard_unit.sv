module hazard_unit (
    input   logic           if_done,
    input   logic           mm_memload,
    input   logic           mm_memstore,
    input   logic           mm_done,
    input   logic           ex_pc_src,
    output  logic           if_stall,
    output  logic           id_stall,
    output  logic           ex_stall,
    output  logic           mm_stall,
    output  logic           wb_stall,
    output  logic           id_flush,
    output  logic           ex_flush
);


    always_comb begin : fetch_stall_update
        if_stall = ~if_done | ((mm_memload | mm_memstore) & ~mm_done);
    end


    always_comb begin : decode_stall_update
        id_stall = ~if_done | ((mm_memload | mm_memstore) & ~mm_done);
    end


    always_comb begin : execute_stall_update
        ex_stall = ~if_done | ((mm_memload | mm_memstore) & ~mm_done);
    end


    always_comb begin : memory_stall_update
        mm_stall = ~if_done | ((mm_memload | mm_memstore) & ~mm_done);
    end


    always_comb begin : writeback_stall_update
        wb_stall = ~if_done | ((mm_memload | mm_memstore) & ~mm_done);
    end


    always_comb begin : id_flush_update
        id_flush = ex_pc_src;
    end


    always_comb begin : ex_flush_update
        ex_flush = ex_pc_src;
    end

    
endmodule