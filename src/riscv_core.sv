module riscv_core #(
    parameter AXI_ID = 0
) (
    axi_if  bus,

    input   logic           clock,
    input   logic           reset_n
);

    logic   [ 1:0]  machine_state;

    // Stall signal lines
    logic           if_stall;
    logic           id_stall;
    logic           ex_stall;
    logic           mm_stall;
    logic           wb_stall;

    // Flush signal lines
    logic           id_flush;
    logic           ex_flush;

    // Instruction fetch signals
    logic           if_done;
    logic   [31:0]  pc_addr;

    // Instruction decode signals
    logic   [31:0]  id_pc;
    logic   [31:0]  id_pc_next;
    logic   [31:0]  id_instr;

    // Execute signals
    logic           ex_fp_mode;
    logic           ex_jalr;
    logic           ex_int_store;
    logic           ex_fp_store;
    logic           ex_memstore;
    logic           ex_memload;
    logic   [2:0]   ex_memsize;
    logic           ex_branch;
    logic           ex_jump;
    logic           ex_alu_imm;
    logic           ex_alu_pc;
    logic   [ 3:0]  ex_alu_block;
    logic   [ 2:0]  ex_alu_ctrl;
    logic   [ 1:0]  ex_result_src;
    logic   [ 1:0]  ex_upper_imm;

    logic   [ 2:0]  ex_rm;
    logic   [31:0]  ex_pc;
    logic   [31:0]  ex_pc_next;
    logic   [63:0]  ex_imm_ext;
    logic   [ 4:0]  ex_read_addr1;
    logic   [ 4:0]  ex_read_addr2;
    logic   [ 4:0]  ex_read_addr3;
    logic   [63:0]  ex_read_data1;
    logic   [63:0]  ex_read_data2;
    logic   [63:0]  ex_read_data3;
    logic           ex_pc_src;
    logic   [ 4:0]  ex_return_addr;
    logic   [31:0]  ex_pc_target;

    logic   [ 1:0]  ex_fwd_sel1;
    logic   [ 1:0]  ex_fwd_sel2;

    logic   [63:0]  ex_alu_result;
    logic   [63:0]  ex_fwd_rs2;


    // Memory signals
    logic           mm_int_store;
    logic           mm_fp_store;
    logic           mm_memstore;
    logic           mm_memload;
    logic   [ 1:0]  mm_result_src;
    logic   [31:0]  mm_pc;
    logic   [31:0]  mm_pc_next;
    logic   [63:0]  mm_alu_result;
    logic   [ 4:0]  mm_return_addr;
    logic   [63:0]  mm_result;
    logic           mm_done;
    logic   [63:0]  mm_data;

    // Write back signals
    logic           wb_int_store;
    logic           wb_fp_store;
    logic   [31:0]  wb_pc_next;
    logic   [ 4:0]  wb_return_addr;
    logic   [ 1:0]  wb_result_src;
    logic   [63:0]  wb_alu_result;
    logic   [63:0]  wb_data;
    
    logic   [63:0]  wb_result;

    // Pipeline stages top blocks
    fetch_top   fetch   (.*);
    decode_top  decode  (.*);
    execute_top execute (.*);
    memory_top  memory  (.*);
    write_top   write   (.*);


    memory_unit #(AXI_ID) mmu (
        .*,
        .fetch_addr     (pc_addr[31:0]),
        .fetch_data     (id_instr),
        .fetch_valid    (if_done),
        .load_enable    (ex_memload),
        .store_enable   (ex_memstore),
        .size           (ex_memsize),
        .address        (ex_alu_result[31:0]),
        .store_data     (ex_fwd_rs2),
        .load_data      (mm_data),
        .mmu_ready      (mm_done)
    );

    forwarding_unit fwd_unit    (.*);
    hazard_unit     hzd_unit    (.*);


    always_ff @( posedge clock ) begin : machine_state_update
        if (~reset_n)
            machine_state <= 2'b11;
    end
    
endmodule