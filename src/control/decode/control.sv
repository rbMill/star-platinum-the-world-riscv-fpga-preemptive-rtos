module control (
    input   logic   [ 6:0]  opcode,
    input   logic   [ 2:0]  funct3,
    input   logic   [ 4:0]  funct5,
    input   logic   [ 6:0]  funct7,
    input   logic   [ 3:0]  fence_pred,
    input   logic   [ 3:0]  fence_succ,
    input   logic   [11:0]  system_imm,
    output  logic   [ 2:0]  imm_src,
    output  logic           id_invalid_instr,
    output  logic           id_fp_mode,
    output  logic   [ 1:0]  id_csr_op,
    output  logic           id_jalr,
    output  logic           id_int_store,
    output  logic           id_fp_store,
    output  logic           id_memstore,
    output  logic           id_memload,
    output  logic   [ 2:0]  id_memsize,
    output  logic           id_branch,
    output  logic           id_jump,
    output  logic           id_fence,
    output  logic           id_alu_imm,
    output  logic   [ 1:0]  id_alu_group,
    output  logic   [ 4:0]  id_alu_ctrl,
    output  logic   [ 1:0]  id_result_src,
    output  logic   [ 1:0]  id_upper_imm,
    output  logic           id_csr_active,
    output  logic           id_ecall_trig,
    output  logic           id_ebreak_trig,
    output  logic           id_mret_trig
);


    always_comb begin : imm_src_update
        casez (opcode)

            // I-type
            7'b00z0011 : imm_src = 3'b000;
            7'b1100111 : imm_src = 3'b000;
            7'b1110011 : imm_src = 3'b000;

            // S-type
            7'b0100011 : imm_src = 3'b001;

            // B-type
            7'b1100011 : imm_src = 3'b010;

            // U-type
            7'b0z10111 : imm_src = 3'b011;

            // J-type
            7'b1101111 : imm_src = 3'b100;

            // CSR
            7'b1110011 : imm_src = 3'b101;

            default: imm_src = 3'bX;

        endcase
    end


    always_comb begin : fp_mode_update
        id_fp_mode = 1'b0;
    end


    always_comb begin : csr_op_update
        if (opcode == 7'b1110011)
            id_csr_op = funct3[1:0];
        else
            id_csr_op = 2'b00;
    end


    always_comb begin : jalr_update
        id_jalr = opcode == 7'b1100111;
    end


    always_comb begin : int_store_update
        id_int_store = (opcode ==? 7'b0z10011) || ((opcode == 7'b0000011) && (funct3 inside {3'h0, 3'h1, 3'h2, 3'h4, 3'h5})) || (opcode == 7'b1101111) || ((opcode == 7'b1100111) && (funct3 == 3'b000)) || (opcode ==? 7'b0z10111) || ((opcode == 7'b1110011) & |funct3[1:0]);
    end

    // TO-DO: Store FP to reg signal
    always_comb begin : fp_store_update
        id_fp_store = (opcode == 7'b0000111);
    end

    always_comb begin : memstore_update
        id_memstore = (opcode == 7'b0100011) && (funct3 inside {[3'h0:3'h2]});
    end


    always_comb begin : memload_update
        id_memload = (opcode == 7'b0000011) && (funct3 inside {3'h0, 3'h1, 3'h2, 3'h4, 3'h5});
    end


    always_comb begin : memsize_update
        if (opcode ==? 7'b0z00111)
            id_memsize = {1'b1, funct3[1:0]};
        else
            id_memsize = funct3;
    end


    always_comb begin : branch_update
        id_branch = (opcode == 7'b1100011) && ~(funct3 inside {3'h2, 3'h3}); // Branch instruction
    end


    always_comb begin : jump_update
        id_jump = (opcode == 7'b1101111) || ((opcode == 7'b1100111) & (funct3 == 3'h0));
    end


    always_comb begin
        id_fence = (opcode == 7'b0001111) & (funct3 == 3'b000) & (fence_pred != 4'b0) & (fence_succ != 4'b0);
    end


    always_comb begin : alu_imm_update
        id_alu_imm = (opcode ==? 7'b00z0011) | (opcode ==? 7'b0z00011) | (opcode ==? 7'b0z10111) | ((opcode == 7'b1110011) & funct3[2]);
    end


    always_comb begin : alu_block_op_update
        logic   int_add_sub;
        logic   int_logical;
        logic   int_logical_imm;
        logic   int_mul;
        logic   int_cmpr;
        logic   int_div;
        logic   load_store;
        logic   branch;
        logic   upper_imm;

        int_add_sub = (funct3 == 3'h0) && ((opcode == 7'b0010011) || ((opcode == 7'b0110011) && (funct7 inside {7'h00, 7'h20})));

        if ((opcode == 7'b0110011) && ~(funct3 inside {3'h0, 3'h2, 3'h3}))
            int_logical = (funct3 == 3'h5) ? (funct7 ==? 7'b0z0_0000) : (funct7 == 7'b0);
        else
            int_logical = 1'b0;

        if ((opcode == 7'b0010011) && (funct3 inside {3'h4, 3'h6, 3'h7}))
            int_logical_imm = 1'b1;
        else if ((opcode == 7'b0010011) && (funct3 == 3'h1) && (funct7 == 7'b0))
            int_logical_imm = 1'b1;
        else if ((opcode == 7'b0010011) && (funct3 == 3'h5) && (funct7 ==? 7'b0z0_0000))
            int_logical_imm = 1'b1;
        else
            int_logical_imm = 1'b0;

        int_cmpr = (((opcode == 7'b0110011) && (funct7 == 7'h00)) || (opcode == 7'b0010011)) && (funct3 inside {3'h2, 3'h3});
        int_mul = (opcode == 7'b0110011) && (funct7 == 7'h01) && (funct3 ==? 3'b0zz);
        int_div = (opcode == 7'b0110011) && (funct7 == 7'h01) && (funct3 ==? 3'b1zz);

        load_store = (opcode ==? 7'b0z00z11);
        branch = (opcode == 7'b1100011);
        upper_imm = (opcode ==? 7'b0z10111);

        id_csr_active  = (opcode == 7'b1110011) & |funct3[1:0];

        id_ecall_trig  = (opcode == 7'b1110011) & (funct3 == 3'b0) & (system_imm == 12'h0);
        id_ebreak_trig = (opcode == 7'b1110011) & (funct3 == 3'b0) & (system_imm == 12'h1);
        id_mret_trig   = (opcode == 7'b1110011) & (funct3 == 3'b0) & (system_imm == 12'h302);

        id_invalid_instr = ~(int_add_sub | int_logical | int_logical_imm | id_jump | id_fence | int_cmpr | int_mul | int_div | load_store | branch | upper_imm | id_csr_active | id_ecall_trig | id_ebreak_trig | id_mret_trig);

        if (int_add_sub | id_jump | id_fence | load_store | upper_imm | id_csr_active | id_ecall_trig | id_ebreak_trig | id_mret_trig) begin
            id_alu_group = 2'b0;
            id_alu_ctrl  = ((opcode == 7'b0110011) & (funct7 == 7'h20)) ? 5'h1 : 5'h0;
        end

        else if (int_logical | int_logical_imm) begin
            id_alu_group     = 2'h2;
            id_alu_ctrl[4:3] = 2'h3;

            case (funct3)
                3'h4   : id_alu_ctrl[2:0] = 3'h0;
                3'h6   : id_alu_ctrl[2:0] = 3'h1;
                3'h7   : id_alu_ctrl[2:0] = 3'h2;
                3'h1   : id_alu_ctrl[2:0] = 3'h3;
                3'h5   : id_alu_ctrl[2:0] = (funct7 == 7'h20) ? 3'h5 : 3'h4;
                default: id_alu_ctrl[2:0] = 3'hX;
            endcase
        end

        else if (int_mul) begin
            id_alu_group = 2'b0;
            id_alu_ctrl  = {3'b010, funct3[1:0]};
        end

        else if (int_div) begin
            id_alu_group = 2'h1;
            id_alu_ctrl = {3'b0, funct3[0], funct3[1]};
        end

        else if (int_cmpr | branch) begin
            id_alu_group     = 2'h0;
            id_alu_ctrl[4:3] = 2'h3;

            case (funct3)
                3'h0   : id_alu_ctrl[2:0] = 3'h4;
                3'h1   : id_alu_ctrl[2:0] = 3'h5;
                3'h2   : id_alu_ctrl[2:0] = 3'h0;
                3'h3   : id_alu_ctrl[2:0] = 3'h1;
                3'h4   : id_alu_ctrl[2:0] = 3'h0;
                3'h5   : id_alu_ctrl[2:0] = 3'h2;
                3'h6   : id_alu_ctrl[2:0] = 3'h1;
                3'h7   : id_alu_ctrl[2:0] = 3'h3;
                default: id_alu_ctrl[2:0] = 3'hX;
            endcase
        end

        else begin
            id_alu_group = 2'h0;
            id_alu_ctrl = 5'h0;
        end
        
    end


    always_comb begin : upper_imm_update
        if (opcode == 7'b0010111)
            id_upper_imm = 2'b01;
        else if (opcode == 7'b0110111)
            id_upper_imm = 2'b10;
        else if (id_csr_active & funct3[2])
            id_upper_imm = 2'b11;
        else
            id_upper_imm = 2'b00;
    end


    always_comb begin : regsrc_update
        casez (opcode)
            7'b0z10z11 : id_result_src = 2'b00;
            7'b0000011 : id_result_src = {1'b0, (funct3 inside {3'h0, 3'h1, 3'h2, 3'h4, 3'h5})};
            7'b110z111 : id_result_src = 2'b10;
            7'b1110011 : id_result_src = 2'b11;

            default: id_result_src = 2'bX;
        endcase
    end

    
endmodule