import excpt_typedefs::*;
module riscv_core #(
    parameter AXI_ID = 0
) (
    axi_if  bus0,
    axi_if  bus1,

    input   logic           clock,
    input   logic           reset_n,
    input   logic   [63:0]  mtime,

    input   logic           soft_intr,
    input   logic           timer_intr,

    input   logic           irq_uart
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
    logic           mm_flush;

    // Instruction fetch signals
    logic           if_done;
    logic           alu_done;
    // logic   [31:0]  if_pc;

    // Valid indicator signals
    logic           id_valid;
    logic           ex_valid;
    logic           mm_valid;
    logic           wb_valid;

    // Instruction decode signals
    logic   [31:0]  id_pc;
    logic   [31:0]  id_pc_next;
    logic   [31:0]  id_instr;

    // Execute signals
    logic           ex_fp_mode_rs1;
    logic           ex_fp_mode_rs2;
    logic   [ 3:0]  ex_atomic_op;
    logic           ex_atomic;    
    logic           ex_jalr;
    logic           ex_int_store;
    logic           ex_fp_store;
    logic           ex_memstore;
    logic           ex_memload;
    logic   [2:0]   ex_memsize;
    logic           ex_branch;
    logic           ex_jump;
    logic           ex_fence;
    logic           ex_fencei;
    logic   [ 1:0]  ex_alu_imm;
    logic   [ 1:0]  ex_alu_group;
    logic   [ 4:0]  ex_alu_ctrl;
    logic   [ 1:0]  ex_result_src;
    logic   [ 1:0]  ex_upper_imm;

    logic   [ 2:0]  ex_rm;
    logic           ex_csr_active;
    logic   [11:0]  ex_csr_addr;
    logic   [ 1:0]  ex_csr_op;
    logic   [31:0]  ex_csr_in;
    logic   [31:0]  ex_pc;
    logic   [31:0]  ex_pc_next;
    logic   [31:0]  ex_instr;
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
    logic   [ 1:0]  ex_fwd_sel3;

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
    logic   [31:0]  mm_csr_out;
    logic   [ 4:0]  mm_return_addr;
    logic   [63:0]  mm_result;
    logic           mm_done;
    logic   [63:0]  mm_data;

    // Write back signals
    logic           wb_int_store;
    logic           wb_fp_store;
    logic   [31:0]  wb_pc_next;
    logic   [31:0]  wb_csr_out;
    logic   [ 4:0]  wb_return_addr;
    logic   [ 1:0]  wb_result_src;
    logic   [63:0]  wb_alu_result;
    logic   [63:0]  wb_data;
    
    logic   [63:0]  wb_result;


    // Exception signals
    logic   invalid_instr;
    logic   invalid_csr_write;
    logic   misalign_jump;
    logic   misalign_load;
    logic   misalign_store;
    logic   ecall_trig;
    logic   ebreak_trig;
    logic   mret_trig;
    
    logic           global_enable;
    logic           trap_pending;
    logic           trap_confirm;
    logic           trap_trig;
    logic   [31:0]  trap_number;
    logic   [31:0]  trap_pc;
    logic   [31:0]  trap_value;
    logic           ex_ready;
    logic           mode_vector;

    // PMA Signals
    logic        pma_exception;
    excpt_type_t pma_excpt_type;

    // CSR signals
    logic   [ 2:0]  rm_csr;
    logic   [31:0]  mie_csr;
    logic   [31:0]  mip_csr;
    logic   [31:0]  mtvec_csr;
    logic   [31:0]  mepc_csr;
    logic   [ 1:0]  mpp_csr;

    logic   [ 4:0]  fpu_flags;
    logic           fp_disabled;
    logic           fp_illegal;


    // Pipeline stages top blocks
    fetch_top   #(AXI_ID) fetch   (.*, .bus (bus0));
    decode_top  decode  (.*);
    execute_top execute (.*);
    memory_top  memory  (.*);
    write_top   write   (.*);


    memory_unit #(AXI_ID + 8'd128) mmu (
        .*,
        .bus            (bus1),
        .load_enable    (ex_memload),
        .store_enable   (ex_memstore),
        .fence_enable   (ex_fence),
        .size           (ex_memsize),
        .address        (ex_alu_result[31:0]),
        .store_data     (ex_fwd_rs2),
        .load_data      (mm_data),
        .mmu_ready      (mm_done)
    );

    forwarding_unit fwd_unit    (.*);
    hazard_unit     hzd_unit    (.*);
    trap_handler    trp_hndl    (.*, .invalid_instr (invalid_instr | fp_illegal));

    // Any floating-point instruction is illegal while mstatus.FS is off
    assign fp_illegal = fp_disabled & (ex_fp_mode_rs1 | ex_fp_mode_rs2 | ex_fp_store);

    assign ex_ready = if_done & mm_done & alu_done;

    csr rvcsr (
        .*,
        .ex_fp_mode ((ex_fp_mode_rs2 | ex_fp_store) & ~trap_trig),
        .flags_in   (fpu_flags),
        .csr_active (ex_csr_active & ~trap_trig),   // a cancelled instruction must not write
        .csr_op     (ex_csr_op),
        .csr_in     (ex_csr_in),
        .csr_addr   (ex_csr_addr),
        .csr_write  ((ex_csr_op == 2'b01) | (|ex_instr[19:15])),
        .csr_out    (mm_csr_out)
    );


    always_ff @( posedge clock ) begin : machine_state_update
        if (~reset_n)
            machine_state <= 2'b11;
        else if (trap_trig & ~mm_stall)
            machine_state <= 2'b11;
        else if (mret_trig & ~mm_stall)
            machine_state <= mpp_csr;
    end

    pma_check pma_checker (
        .store_i     (ex_memstore),
        .load_i      (ex_memload),
        .amo_i       (|ex_atomic_op & ex_atomic),
        .pc_src_i    (ex_pc_src),
        .memsize_i   (ex_memsize),
        .mem_addr_i  (ex_alu_result[31:0]),
        .pc_next_i   (ex_pc_next),
        .pc_target_i (ex_pc_target),
        .excpt_type_o(pma_excpt_type),
        .exception_o (pma_exception)
    );

    always_comb begin : PMA_ASSIGN_TO_EXCEPTION_SIGNALS
        misalign_jump = pma_excpt_type.misalign_jump;
        misalign_load = pma_excpt_type.misalign_load;
        misalign_store = pma_excpt_type.misalign_store;
    end



    // Performance counters
    // (* noprune *) logic [63:0]  cycles_ls;
    // (* noprune *) logic [63:0]  count_ls;
    // (* noprune *) logic [63:0]  count_jump;
    // (* noprune *) logic [63:0]  count_other;


    // always_ff @( posedge clock ) begin : cycles_ls_update
    //     if (~reset_n)
    //         cycles_ls <= '0;
    //     else if (mm_memload | mm_memstore)
    //         cycles_ls <= cycles_ls + 1'b1;
    // end


    // always_ff @( posedge clock ) begin : count_ls_update
    //     if (~reset_n)
    //         count_ls <= '0;
    //     else if ((mm_memload | mm_memstore) & ~mm_stall)
    //         count_ls <= count_ls + 1'b1;
    // end


    // always_ff @( posedge clock ) begin : count_jump_update
    //     if (~reset_n)
    //         count_jump <= '0;
    //     else if (ex_pc_src & ~mm_stall)
    //         count_jump <= count_jump + 1'b1;
    // end


    // always_ff @( posedge clock ) begin : count_other_update
    //     if (~reset_n)
    //         count_other <= '0;
    //     else if (~(mm_memload | mm_memstore | ex_pc_src) & ~mm_stall)
    //         count_other <= count_other + 1'b1;
    // end
    
    
endmodule