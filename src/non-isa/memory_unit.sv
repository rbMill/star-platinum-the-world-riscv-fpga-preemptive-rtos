// typedef struct packed {
//     logic   [19:0]  virtual_page;
//     logic   [19:0]  physical_page;
//     logic           valid;
//     logic           dirty;
//     logic           global;
//     logic           read_access;
//     logic           write_access;
//     logic           execute_access;
//     logic   [31:0]  proc_id;
//     logic   [ 7:0]  last_use;
// } tlb_entry_t;


module memory_unit (
    input   logic           clock,
    input   logic   [31:0]  pc,
    input   logic   [31:0]  mem_addr,
    output  logic           mmu_done
);




    
endmodule