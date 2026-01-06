module hazard_unit (
    input   logic           mm_memload,
    input   logic           mm_memstore,
    input   logic           mm_done,
    output  logic           if_stall,
    output  logic           id_stall,
    output  logic           ex_stall,
    output  logic           mm_stall,
    output  logic           wb_stall
);


    always_comb begin : fetch_stall_update
        if_stall = (mm_memload | mm_memstore) & ~mm_done;
    end


    always_comb begin : decode_stall_update
        id_stall = (mm_memload | mm_memstore) & ~mm_done;
    end


    always_comb begin : execute_stall_update
        ex_stall = (mm_memload | mm_memstore) & ~mm_done;
    end


    always_comb begin : memory_stall_update
        mm_stall = (mm_memload | mm_memstore) & ~mm_done;
    end


    always_comb begin : writeback_stall_update
        wb_stall = (mm_memload | mm_memstore) & ~mm_done;
    end

    
endmodule