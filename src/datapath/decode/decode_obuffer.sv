module decode_obuffer (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           ex_stall,
    input   logic           ex_flush,
    input   logic           id_invalid_instr,
    input   logic           id_ecall_trig,
    input   logic           id_ebreak_trig,
    input   logic           id_mret_trig,
    input   logic           id_fp_mode_rs1,
    input   logic           id_fp_mode_rs2,
    input   logic   [ 2:0]  id_atomic_op,
    input   logic           id_atomic,
    input   logic           id_jalr,
    input   logic           id_int_store,
    input   logic           id_fp_store,
    input   logic           id_memstore,
    input   logic           id_memload,
    input   logic   [ 2:0]  id_memsize,
    input   logic           id_branch,
    input   logic           id_jump,
    input   logic           id_fence,
    input   logic           id_fencei,
    input   logic   [ 1:0]  id_alu_imm,
    input   logic   [ 1:0]  id_alu_group,
    input   logic   [ 4:0]  id_alu_ctrl,
    input   logic   [ 1:0]  id_result_src,
    input   logic   [ 1:0]  id_upper_imm,
    input   logic   [ 2:0]  id_rm,
    input   logic           id_csr_active,
    input   logic   [ 1:0]  id_csr_op,
    input   logic   [11:0]  id_csr_addr,
    input   logic   [ 4:0]  id_read_addr1,
    input   logic   [ 4:0]  id_read_addr2,
    input   logic   [ 4:0]  id_read_addr3,
    input   logic   [ 4:0]  id_return_addr,
    input   logic   [31:0]  id_pc,
    input   logic   [31:0]  id_pc_next,
    input   logic   [31:0]  id_instr,
    input   logic   [63:0]  id_imm_ext,
    input   logic   [63:0]  id_read_data1,
    input   logic   [63:0]  id_read_data2,
    input   logic   [63:0]  id_read_data3,
    input   logic           id_valid,
    output  logic           ex_valid,
    output  logic           invalid_instr,
    output  logic           ecall_trig,
    output  logic           ebreak_trig,
    output  logic           mret_trig,
    output  logic           ex_fp_mode_rs1,
    output  logic           ex_fp_mode_rs2,
    output  logic   [ 2:0]  ex_atomic_op,
    output  logic           ex_atomic,
    output  logic           ex_jalr,
    output  logic           ex_int_store,
    output  logic           ex_fp_store,
    output  logic           ex_memstore,
    output  logic           ex_memload,
    output  logic   [ 2:0]  ex_memsize,
    output  logic           ex_branch,
    output  logic           ex_jump,
    output  logic           ex_fence,
    output  logic           ex_fencei,
    output  logic   [ 1:0]  ex_alu_imm,
    output  logic   [ 1:0]  ex_alu_group,
    output  logic   [ 4:0]  ex_alu_ctrl,
    output  logic   [ 1:0]  ex_result_src,
    output  logic   [ 1:0]  ex_upper_imm,
    output  logic   [ 2:0]  ex_rm,
    output  logic           ex_csr_active,
    output  logic   [ 1:0]  ex_csr_op,
    output  logic   [11:0]  ex_csr_addr,
    output  logic   [ 4:0]  ex_read_addr1,
    output  logic   [ 4:0]  ex_read_addr2,
    output  logic   [ 4:0]  ex_read_addr3,
    output  logic   [ 4:0]  ex_return_addr,
    output  logic   [31:0]  ex_pc,
    output  logic   [31:0]  ex_pc_next,
    output  logic   [31:0]  ex_instr,
    output  logic   [63:0]  ex_imm_ext,
    output  logic   [63:0]  ex_read_data1,
    output  logic   [63:0]  ex_read_data2,
    output  logic   [63:0]  ex_read_data3
);

    always_ff @( posedge clock ) begin : valid_signal
        if (~reset_n)
            ex_valid <= 1'b0;
        else if (ex_stall) begin
            ex_valid <= ex_valid;
        end
        else if (ex_flush) begin
            ex_valid <= 1'b0;
        end
        else begin
            ex_valid <= id_valid;
        end
    end

    always_ff @( posedge clock ) begin : invalid_instr_update
        if (~reset_n)
            invalid_instr <= 1'b0;
        else if (ex_stall)
            invalid_instr <= invalid_instr;
        else if (ex_flush)
            invalid_instr <= 1'b0;
        else
            invalid_instr <= id_invalid_instr;
    end


    always_ff @( posedge clock ) begin : ecall_trig_update
        if (~reset_n)
            ecall_trig <= 1'b0;
        else if (ex_stall)
            ecall_trig <= ecall_trig;
        else if (ex_flush)
            ecall_trig <= 1'b0;
        else
            ecall_trig <= id_ecall_trig;
    end


    always_ff @( posedge clock ) begin : ebreak_trig_update
        if (~reset_n)
            ebreak_trig <= 1'b0;
        else if (ex_stall)
            ebreak_trig <= ebreak_trig;
        else if (ex_flush)
            ebreak_trig <= 1'b0;
        else
            ebreak_trig <= id_ebreak_trig;
    end


    always_ff @( posedge clock ) begin : mret_trig_update
        if (~reset_n)
            mret_trig <= 1'b0;
        else if (ex_stall)
            mret_trig <= mret_trig;
        else if (ex_flush)
            mret_trig <= 1'b0;
        else
            mret_trig <= id_mret_trig;
    end


    always_ff @( posedge clock ) begin : fp_mode_rs1_update
        if (~reset_n)
            ex_fp_mode_rs1 <= 1'b0;
        else if (ex_stall)
            ex_fp_mode_rs1 <= ex_fp_mode_rs1;
        else if (ex_flush)
            ex_fp_mode_rs1 <= 1'b0;
        else
            ex_fp_mode_rs1 <= id_fp_mode_rs1;
    end


    always_ff @( posedge clock ) begin : fp_mode_rs2_update
        if (~reset_n)
            ex_fp_mode_rs2 <= 1'b0;
        else if (ex_stall)
            ex_fp_mode_rs2 <= ex_fp_mode_rs2;
        else if (ex_flush)
            ex_fp_mode_rs2 <= 1'b0;
        else
            ex_fp_mode_rs2 <= id_fp_mode_rs2;
    end


    always_ff @( posedge clock ) begin : jalr_update
        if (~reset_n)
            ex_jalr <= 1'b0;
        else if (ex_stall)
            ex_jalr <= ex_jalr;
        else if (ex_flush)
            ex_jalr <= 1'b0;
        else
            ex_jalr <= id_jalr;
    end

    always_ff @( posedge clock ) begin : atomic_op_update
        if (~reset_n)
            ex_atomic_op <= 3'd0;
        else if (ex_stall)
            ex_atomic_op <= ex_atomic_op;
        else if (ex_flush)
            ex_atomic_op <= 3'd0;
        else
            ex_atomic_op <= id_atomic_op;
    end

    always_ff @( posedge clock ) begin : atomic_update
        if (~reset_n)
            ex_atomic <= 1'b0;
        else if (ex_stall)
            ex_atomic <= ex_atomic;
        else if (ex_flush)
            ex_atomic <= 1'b0;
        else
            ex_atomic <= id_atomic;
    end

    always_ff @( posedge clock ) begin : int_store_update
        if (~reset_n)
            ex_int_store <= 1'b0;
        else if (ex_stall)
            ex_int_store <= ex_int_store;
        else if (ex_flush)
            ex_int_store <= 1'b0;
        else
            ex_int_store <= id_int_store;
    end


    always_ff @( posedge clock ) begin : fp_store_update
        if (~reset_n)
            ex_fp_store <= 1'b0;
        else if (ex_stall)
            ex_fp_store <= ex_fp_store;
        else if (ex_flush)
            ex_fp_store <= 1'b0;
        else
            ex_fp_store <= id_fp_store;
    end


    always_ff @( posedge clock ) begin : memstore_update
        if (~reset_n)
            ex_memstore <= 1'b0;
        else if (ex_stall)
            ex_memstore <= ex_memstore;
        else if (ex_flush)
            ex_memstore <= 1'b0;
        else
            ex_memstore <= id_memstore;
    end


    always_ff @( posedge clock ) begin : memload_update
        if (~reset_n)
            ex_memload <= 1'b0;
        else if (ex_stall)
            ex_memload <= ex_memload;
        else if (ex_flush)
            ex_memload <= 1'b0;
        else
            ex_memload <= id_memload;
    end


    always_ff @( posedge clock ) begin : memsize_update
        if (~reset_n)
            ex_memsize <= 3'b0;
        else if (ex_stall)
            ex_memsize <= ex_memsize;
        else if (ex_flush)
            ex_memsize <= 3'b0;
        else
            ex_memsize <= id_memsize;
    end


    always_ff @( posedge clock ) begin : branch_update
        if (~reset_n)
            ex_branch <= 1'b0;
        else if (ex_stall)
            ex_branch <= ex_branch;
        else if (ex_flush)
            ex_branch <= 1'b0;
        else
            ex_branch <= id_branch;
    end


    always_ff @( posedge clock ) begin : jump_update
        if (~reset_n)
            ex_jump <= 1'b0;
        else if (ex_stall)
            ex_jump <= ex_jump;
        else if (ex_flush)
            ex_jump <= 1'b0;
        else
            ex_jump <= id_jump;
    end


    always_ff @( posedge clock ) begin : fence_update
        if (~reset_n)
            ex_fence <= 1'b0;
        else if (ex_stall)
            ex_fence <= ex_fence;
        else if (ex_flush)
            ex_fence <= 1'b0;
        else
            ex_fence <= id_fence;
    end

    always_ff @( posedge clock ) begin : fencei_update
        if (~reset_n)
            ex_fencei <= 1'b0;
        else if (ex_stall)
            ex_fencei <= ex_fencei;
        else if (ex_flush)
            ex_fencei <= 1'b0;
        else
            ex_fencei <= id_fencei;
    end


    always_ff @( posedge clock ) begin : alu_imm_update
        if (~reset_n)
            ex_alu_imm <= 2'b0;
        else if (ex_stall)
            ex_alu_imm <= ex_alu_imm;
        else if (ex_flush)
            ex_alu_imm <= 2'b0;
        else
            ex_alu_imm <= id_alu_imm;
    end


    always_ff @( posedge clock ) begin : alu_group_update
        if (~reset_n)
            ex_alu_group <= 2'b0;
        else if (ex_stall)
            ex_alu_group <= ex_alu_group;
        else if (ex_flush)
            ex_alu_group <= 2'b0;
        else
            ex_alu_group <= id_alu_group;
    end


    always_ff @( posedge clock ) begin : alu_ctrl_update
        if (~reset_n)
            ex_alu_ctrl <= 5'b0;
        else if (ex_stall)
            ex_alu_ctrl <= ex_alu_ctrl;
        else if (ex_flush)
            ex_alu_ctrl <= 5'b0;
        else
            ex_alu_ctrl <= id_alu_ctrl;
    end


    always_ff @( posedge clock ) begin : result_src_update
        if (~reset_n)
            ex_result_src <= 2'b0;
        else if (ex_stall)
            ex_result_src <= ex_result_src;
        else if (ex_flush)
            ex_result_src <= 2'b0;
        else
            ex_result_src <= id_result_src;
    end


    always_ff @( posedge clock ) begin : upper_imm_update
        if (~reset_n)
            ex_upper_imm <= 2'b0;
        else if (ex_stall)
            ex_upper_imm <= ex_upper_imm;
        else if (ex_flush)
            ex_upper_imm <= 2'b0;
        else
            ex_upper_imm <= id_upper_imm;
    end


    always_ff @( posedge clock ) begin : rm_update
        if (~reset_n)
            ex_rm <= 3'b0;
        else if (ex_stall)
            ex_rm <= ex_rm;
        else if (ex_flush)
            ex_rm <= 3'b0;
        else
            ex_rm <= id_rm;        
    end


    always_ff @( posedge clock ) begin : csr_active__update
        if (~reset_n)
            ex_csr_active <= 1'b0;
        else if (ex_stall)
            ex_csr_active <= ex_csr_active;
        else if (ex_flush)
            ex_csr_active <= 1'b0;
        else
            ex_csr_active <= id_csr_active;
    end


    always_ff @( posedge clock ) begin : csr_op_update
        if (~reset_n)
            ex_csr_op <= 2'b00;
        else if (ex_stall)
            ex_csr_op <= ex_csr_op;
        else if (ex_flush)
            ex_csr_op <= 2'b00;
        else
            ex_csr_op <= id_csr_op;
    end


    always_ff @( posedge clock ) begin : csr_addr_update
        if (~reset_n)
            ex_csr_addr <= 12'b0;
        else if (ex_stall)
            ex_csr_addr <= ex_csr_addr;
        else if (ex_flush)
            ex_csr_addr <= 12'b0;
        else
            ex_csr_addr <= id_csr_addr;
    end


    always_ff @( posedge clock ) begin : pc_update
        if (~reset_n)
            ex_pc <= 32'b0;
        else if (ex_stall)
            ex_pc <= ex_pc;
        else if (ex_flush)
            ex_pc <= 32'b0;
        else
            ex_pc <= id_pc;
    end


    always_ff @( posedge clock ) begin : pc_next_update
        if (~reset_n)
            ex_pc_next <= 32'b0;
        else if (ex_stall)
            ex_pc_next <= ex_pc_next;
        else if (ex_flush)
            ex_pc_next <= 32'b0;
        else
            ex_pc_next <= id_pc_next;
    end


    always_ff @( posedge clock ) begin : instr_update
        if (~reset_n)
            ex_instr <= 32'b0;
        else if (ex_stall)
            ex_instr <= ex_instr;
        else if (ex_flush)
            ex_instr <= 32'b0;
        else
            ex_instr <= id_instr;
    end


    always_ff @( posedge clock ) begin : imm_ext_update
        if (~reset_n)
            ex_imm_ext <= 64'b0;
        else if (ex_stall)
            ex_imm_ext <= ex_imm_ext;
        else if (ex_flush)
            ex_imm_ext <= 64'b0;
        else
            ex_imm_ext <= id_imm_ext;
    end


    always_ff @( posedge clock ) begin : read_addr1_update
        if (~reset_n)
            ex_read_addr1 <= 5'b0;
        else if (ex_stall)
            ex_read_addr1 <= ex_read_addr1;
        else if (ex_flush)
            ex_read_addr1 <= 5'b0;
        else
            ex_read_addr1 <= id_read_addr1;
    end


    always_ff @( posedge clock ) begin : read_addr2_update
        if (~reset_n)
            ex_read_addr2 <= 5'b0;
        else if (ex_stall)
            ex_read_addr2 <= ex_read_addr2;
        else if (ex_flush)
            ex_read_addr2 <= 5'b0;
        else
            ex_read_addr2 <= id_read_addr2;
    end


    always_ff @( posedge clock ) begin : read_addr3_update
        if (~reset_n)
            ex_read_addr3 <= 5'b0;
        else if (ex_stall)
            ex_read_addr3 <= ex_read_addr3;
        else if (ex_flush)
            ex_read_addr3 <= 5'b0;
        else
            ex_read_addr3 <= id_read_addr3;
    end


    always_ff @( posedge clock ) begin : return_addr_update
        if (~reset_n)
            ex_return_addr <= 5'b0;
        else if (ex_stall)
            ex_return_addr <= ex_return_addr;
        else if (ex_flush)
            ex_return_addr <= 5'b0;
        else
            ex_return_addr <= id_return_addr;
    end


    always_ff @( posedge clock ) begin : read_data1_update
        if (~reset_n)
            ex_read_data1 <= 64'b0;
        else if (ex_stall)
            ex_read_data1 <= ex_read_data1;
        else if (ex_flush)
            ex_read_data1 <= 64'b0;
        else
            ex_read_data1 <= id_read_data1;
    end


    always_ff @( posedge clock ) begin : read_data2_update
        if (~reset_n)
            ex_read_data2 <= 64'b0;
        else if (ex_stall)
            ex_read_data2 <= ex_read_data2;
        else if (ex_flush | id_atomic)
            ex_read_data2 <= 64'b0;
        else
            ex_read_data2 <= id_read_data2;
    end


    always_ff @( posedge clock ) begin : read_data3_update
        if (~reset_n)
            ex_read_data3 <= 64'b0;
        else if (ex_stall)
            ex_read_data3 <= ex_read_data3;
        else if (ex_flush)
            ex_read_data3 <= 64'b0;
        else
            ex_read_data3 <= id_read_data3;
    end
    

endmodule