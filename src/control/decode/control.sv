module control (
    input   logic   [ 6:0]  opcode,
    input   logic   [ 4:0]  rs2,
    input   logic   [ 1:0]  funct2,
    input   logic   [ 2:0]  funct3,
    input   logic   [ 4:0]  funct5,
    input   logic   [ 6:0]  funct7,
    input   logic   [ 3:0]  fence_pred,
    input   logic   [ 3:0]  fence_succ,
    input   logic   [11:0]  system_imm,
    output  logic   [ 2:0]  imm_src,
    output  logic           id_invalid_instr,
    output  logic           id_fp_mode_rs1,
    output  logic           id_fp_mode_rs2,
    output  logic   [ 1:0]  id_csr_op,
    output  logic   [ 3:0]  id_atomic_op,
    output  logic           id_atomic,
    output  logic           id_jalr,
    output  logic           id_int_store,
    output  logic           id_fp_store,
    output  logic           id_memstore,
    output  logic           id_memload,
    output  logic   [ 2:0]  id_memsize,
    output  logic           id_branch,
    output  logic           id_jump,
    output  logic           id_fence,
    output  logic           id_fencei,
    output  logic   [ 1:0]  id_alu_imm,
    output  logic   [ 1:0]  id_alu_group,
    output  logic   [ 4:0]  id_alu_ctrl,
    output  logic   [ 1:0]  id_result_src,
    output  logic   [ 1:0]  id_upper_imm,
    output  logic           id_csr_active,
    output  logic           id_ecall_trig,
    output  logic           id_ebreak_trig,
    output  logic           id_mret_trig
);

    logic   int_add_sub;
    logic   int_logical;
    logic   int_logical_imm;
    logic   int_mul;
    logic   int_cmpr;
    logic   int_div;
    logic   int_load;
    logic   int_store;
    // logic   branch;
    logic   int_upper_imm;
    logic   fp_load;
    logic   fp_store;
    logic   fp_sign_inj;
    logic   fp_minmax;
    logic   fp_cmpr;
    logic   f2i_conv;
    logic   i2f_conv;
    logic   f2f_conv;
    logic   fp_classify;
    logic   fp_add_sub_mul;
    logic   fp_fused_mul;
    logic   fp_div_sqrt;
    logic   f2i_move;
    logic   wfi;
    logic   i2f_move;


    always_comb begin : operations
        int_add_sub = (funct3 == 3'h0) && ((opcode == 7'b0010011) || ((opcode == 7'b0110011) && (funct7 inside {7'h00, 7'h20})));
        int_cmpr    = (((opcode == 7'b0110011) && (funct7 == 7'h00)) || (opcode == 7'b0010011)) && (funct3 inside {3'h2, 3'h3});
        int_mul     = (opcode == 7'b0110011) && (funct7 == 7'h01) && (funct3 ==? 3'b0zz);
        int_div     = (opcode == 7'b0110011) && (funct7 == 7'h01) && (funct3 ==? 3'b1zz);

        int_load    = (opcode == 7'b0000011) & (funct3 inside {3'h0, 3'h1, 3'h2, 3'h4, 3'h5});
        int_store   = (opcode == 7'b0100011) & (funct3 inside {3'h0, 3'h1, 3'h2});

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

        // branch = (opcode == 7'b1100011);
        int_upper_imm   = (opcode ==? 7'b0z10111);

        id_csr_active   = (opcode == 7'b1110011) & |funct3[1:0];

        id_ecall_trig   = (opcode == 7'b1110011) & (funct3 == 3'b0) & (system_imm == 12'h0);
        id_ebreak_trig  = (opcode == 7'b1110011) & (funct3 == 3'b0) & (system_imm == 12'h1);
        id_mret_trig    = (opcode == 7'b1110011) & (funct3 == 3'b0) & (system_imm == 12'h302);
        wfi             = (opcode == 7'b1110011) & (funct3 == 3'b0) & (system_imm == 12'h105);     // does nothing, which is allowed
        
        fp_load         = (opcode == 7'b0000111) & (funct3 inside {3'h2, 3'h3});
        fp_store        = (opcode == 7'b0100111) & (funct3 inside {3'h2, 3'h3});
        fp_sign_inj     = (opcode == 7'b1010011) && (funct7 ==? 7'b001000x) && (funct3 inside {3'h0, 3'h1, 3'h2});
        fp_minmax       = (opcode == 7'b1010011) && (funct7 ==? 7'b001010x) && (funct3 inside {3'h0, 3'h1});
        fp_cmpr         = (opcode == 7'b1010011) && (funct7 ==? 7'b101000x) && (funct3 inside {3'h0, 3'h1, 3'h2});
        i2f_conv        = (opcode == 7'b1010011) && (funct7 ==? 7'b110100x) && (rs2 inside {5'h0, 5'h1}) ;
        f2i_conv        = (opcode == 7'b1010011) && (funct7 ==? 7'b110000x) && (rs2 inside {5'h0, 5'h1}) ;
        f2f_conv        = ((opcode == 7'b1010011) && (funct7 == 7'b0100001) && (rs2 == 5'h0)) || ((opcode == 7'b1010011) && (funct7 == 7'b0100000) && (rs2 == 5'h1)); //F2F
        fp_classify     = (opcode == 7'b1010011) && (funct7 ==? 7'b111000x) && (funct3 == 3'h1);
        fp_add_sub_mul  = ((opcode == 7'b1010011) && (funct7 ==? 7'b0000x0x)) || ((opcode ==? 7'b1010011) && (funct7 ==? 7'b000100x));
        fp_fused_mul    = (opcode ==? 7'b100xx11) && (funct2 ==? 2'b0x);
        fp_div_sqrt     = (opcode ==? 7'b1010011) && (funct7 ==? 7'b0x0110x);
        f2i_move        = (opcode == 7'b1010011) && (funct7 == 7'b1110000) && (rs2 == 5'h0) && (funct3 == 3'h0);
        i2f_move        = (opcode == 7'b1010011) && (funct7 == 7'b1111000) && (rs2 == 5'h0) && (funct3 == 3'h0);

        // Atomic
        if (|funct5[4:2]) begin
            id_atomic_op = {1'b0, funct5[4:2]};
        end
        else if (~|funct5[4:1]) begin
            id_atomic_op = {3'b100, funct5[0]};
        end
        else begin
            id_atomic_op = 0;
        end

        id_atomic = (opcode == 7'b0101111) & (funct5 ==? 5'bzzz00 | funct5 ==? 5'b000zz);

        id_invalid_instr = ~(int_add_sub    | int_logical       | int_logical_imm   | 
                             id_jump        | id_fence          | int_cmpr          | 
                             int_mul        | int_div           | int_load          | 
                             int_store      | fp_load           | fp_store          | 
                             id_branch      | int_upper_imm     | id_csr_active     | 
                             id_ecall_trig  | id_ebreak_trig    | id_mret_trig      | 
                             fp_sign_inj    | fp_minmax         | fp_cmpr           | 
                             f2i_conv       | i2f_conv          | f2f_conv          | 
                             fp_classify    | fp_add_sub_mul    | fp_fused_mul      | 
                             fp_div_sqrt    | f2i_move          | i2f_move          |
                             id_atomic      | id_fencei         | wfi         );

    end

    always_comb begin : imm_src_update
        casez (opcode)

            // I-type
            7'b00z0011 : imm_src = 3'b000;
            7'b0000111 : imm_src = 3'b000;
            7'b1100111 : imm_src = 3'b000;

            // S-type
            7'b0100z11 : imm_src = 3'b001;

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


    always_comb begin : fp_mode_rs1_update
        id_fp_mode_rs1 = fp_sign_inj | fp_minmax | fp_cmpr | f2i_conv | f2f_conv | fp_classify | fp_add_sub_mul | fp_fused_mul | fp_div_sqrt | f2i_move;
    end


    always_comb begin : fp_mode_rs2_update
        id_fp_mode_rs2 = fp_store | fp_sign_inj | fp_minmax | fp_cmpr | f2i_conv | f2f_conv | fp_classify | fp_add_sub_mul | fp_fused_mul | fp_div_sqrt | f2i_move;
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
        id_int_store = (opcode ==? 7'b0z10011) || int_load || (opcode == 7'b1101111) || ((opcode == 7'b1100111) && (funct3 == 3'b000)) || (opcode ==? 7'b0z10111) || id_csr_active || fp_cmpr || f2i_conv || fp_classify || f2i_move || id_atomic;
    end

    // TO-DO: Store FP to reg signal
    always_comb begin : fp_store_update
        id_fp_store = fp_load | fp_sign_inj | fp_minmax | i2f_conv | f2f_conv | fp_add_sub_mul | fp_fused_mul | fp_div_sqrt | i2f_move ;
    end

    always_comb begin : memstore_update
        id_memstore = int_store | fp_store | (id_atomic & (funct5 == 5'h03));
    end


    always_comb begin : memload_update
        id_memload = int_load || fp_load | (id_atomic & (funct5 != 5'h03));
    end


    always_comb begin : memsize_update
        if (opcode ==? 7'b0z00111)
            id_memsize = {1'b1, funct3[1:0]};
        else if (id_atomic)
            id_memsize = 3'b010;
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
        id_fence = (opcode == 7'b0001111) & (funct3 == 3'b000);
    end

    always_comb begin
        id_fencei = (opcode == 7'b0001111) & (funct3 == 3'b001);
    end


    always_comb begin : alu_imm_update
        if ((opcode ==? 7'b00z0011) | (opcode ==? 7'b0z00111) | (opcode ==? 7'b0z00011) | (opcode ==? 7'b0z10111) | ((opcode == 7'b1110011) & funct3[2])) begin
            id_alu_imm = 2'b01;
        end
        else if (((opcode == 7'b1010011) && (funct7 ==? 7'b111x000)) | id_atomic)  begin
            id_alu_imm = 2'b10;
        end
        else begin
            id_alu_imm = 2'b00;
        end
    end


    always_comb begin : alu_block_op_update

        if (int_add_sub | id_jump | id_fence | int_load | int_store | fp_load | fp_store | int_upper_imm | id_csr_active | id_ecall_trig | id_ebreak_trig | id_mret_trig) begin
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

        else if (int_cmpr | id_branch) begin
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

        else if (fp_sign_inj) begin
            id_alu_group = 2'h3;
            id_alu_ctrl  = {1'd0, funct7[0],~funct3};
        end

        else if (fp_minmax) begin
            id_alu_group = 2'h3;
            id_alu_ctrl  = {3'b101, funct3[0], funct7[0]};
        end

        else if (fp_cmpr) begin
            id_alu_group = 2'h3;
            id_alu_ctrl  = {1'b0, funct7[0], funct3};
        end

        else if (f2i_conv | i2f_conv) begin
            id_alu_group = 2'h3;
            id_alu_ctrl  = {2'b11, rs2[0], (funct7[0] ^ funct7[3]), funct7[0]};
        end

        else if (f2f_conv) begin
            id_alu_group = 2'h3;
            id_alu_ctrl  = {4'b1000, rs2[0]};
        end

        else if (fp_classify) begin
            id_alu_group = 2'h3;
            id_alu_ctrl  = {4'b1001, funct7[0]};
        end

        else if (fp_add_sub_mul) begin
            id_alu_group = 2'h0;
            id_alu_ctrl  = {1'b0, funct7[3], 1'b1, funct7[0], funct7[2]};
        end

        else if (fp_fused_mul) begin
            id_alu_group = 2'h0;
            id_alu_ctrl  = {2'b10, funct2[0], opcode[3], ^opcode[3:2]};
        end

        else if (fp_div_sqrt) begin
            id_alu_group = 2'h1;
            id_alu_ctrl  = {3'bxx1, funct7[0], funct7[5]};
        end

        else if (i2f_move | f2i_move) begin
            id_alu_group = 2'h3;
            id_alu_ctrl  = {1'b0, ~funct7[3], 3'b011};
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
        case (1'b1)
            int_add_sub     : id_result_src = 2'b00;
            int_cmpr        : id_result_src = 2'b00;
            int_mul         : id_result_src = 2'b00;
            int_div         : id_result_src = 2'b00;
            int_load        : id_result_src = 2'b01;
            int_logical     : id_result_src = 2'b00;
            int_logical_imm : id_result_src = 2'b00;
            id_jump         : id_result_src = 2'b10;
            int_upper_imm   : id_result_src = 2'b00;
            id_csr_active   : id_result_src = 2'b11;
            fp_load         : id_result_src = 2'b01;
            fp_sign_inj     : id_result_src = 2'b00;
            fp_minmax       : id_result_src = 2'b00;
            fp_cmpr         : id_result_src = 2'b00;
            f2i_conv        : id_result_src = 2'b00;
            i2f_conv        : id_result_src = 2'b00;
            f2f_conv        : id_result_src = 2'b00;
            fp_classify     : id_result_src = 2'b00;
            fp_add_sub_mul  : id_result_src = 2'b00;
            fp_fused_mul    : id_result_src = 2'b00;
            fp_div_sqrt     : id_result_src = 2'b00;
            f2i_move        : id_result_src = 2'b00;
            i2f_move        : id_result_src = 2'b00;
            id_atomic       : id_result_src = 2'b01;

            default: id_result_src = 2'bX;
        endcase
    end

    
endmodule