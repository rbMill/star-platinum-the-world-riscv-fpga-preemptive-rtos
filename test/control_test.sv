`ifdef VERILATOR
    `include "src/control.v"
    `include "include/constants.vh"
`endif 

`timescale 1ps/1ps
module tb_control;

    task expect_out(
        input       regwrite,
        input [1:0] result_src,
        input       mem_write,
        input [2:0] load_store,
        input [1:0] jump,
        input [1:0] branch,
        input       upper_imm,
        input       alu_src,
        input [3:0] alu_ctrl,
        input [2:0] imm_src,
        input       exp_regwrite,
        input [1:0] exp_result_src,
        input       exp_mem_write,
        input [2:0] exp_load_store,
        input [1:0] exp_jump,
        input [1:0] exp_branch,
        input       exp_upper_imm,
        input       exp_alu_src,
        input [3:0] exp_alu_ctrl,
        input [2:0] exp_imm_src
    );
        begin
            assert (
                    ({regwrite, result_src, mem_write, jump, branch, upper_imm,alu_src, alu_ctrl, imm_src} 
                    == {exp_regwrite, exp_result_src, exp_mem_write, exp_jump, exp_branch, exp_upper_imm, exp_alu_src, exp_alu_ctrl, exp_imm_src})
                    && (load_store === exp_load_store)
                    )
                    begin
                        $fdisplay(file, "Passed");
                    end
            else begin
                $fdisplay(file, "Failed");
                $error("\nTest Failed");
                $fdisplay(file, "op = %2h funct3 = %1h funct7 = %2h", op, funct3, funct7);
                if (regwrite    != exp_regwrite     ) $fdisplay(file, "regwrite   : Act = %4b , Exp = %4b", regwrite, exp_regwrite);
                if (result_src  != exp_result_src   ) $fdisplay(file, "result_src : Act = %4b , Exp = %4b", result_src, exp_result_src);
                if (mem_write   != exp_mem_write    ) $fdisplay(file, "mem_write  : Act = %4b , Exp = %4b", mem_write, exp_mem_write);
                if (load_store  != exp_load_store   ) $fdisplay(file, "load_store : Act = %4b , Exp = %4b", load_store, exp_load_store);
                if (jump        != exp_jump         ) $fdisplay(file, "jump       : Act = %4b , Exp = %4b", jump, exp_jump);
                if (branch      != exp_branch       ) $fdisplay(file, "branch     : Act = %4b , Exp = %4b", branch, exp_branch);
                if (upper_imm   != exp_upper_imm    ) $fdisplay(file, "upper_imm  : Act = %4b , Exp = %4b", upper_imm, exp_upper_imm);
                if (alu_src     != exp_alu_src      ) $fdisplay(file, "alu_src    : Act = %4b , Exp = %4b", alu_src, exp_alu_src);
                if (alu_ctrl    != exp_alu_ctrl     ) $fdisplay(file, "alu_ctrl   : Act = %4b , Exp = %4b", alu_ctrl, exp_alu_ctrl);
                if (imm_src     != exp_imm_src      ) $fdisplay(file, "imm_src    : Act = %4b , Exp = %4b", imm_src, exp_imm_src);
                $fclose(file);
                $finish(1);
            end 
        end
    endtask

    reg [6:0] op_list [0:8];
    reg [6:0] funct7_list [0:1];
    reg [6:0] op;
    reg [2:0] funct3;
    reg [6:0] funct7;
    reg [31:0] funct3_buf;
    reg [31:0] funct7_index;
    reg [31:0] op_index;
    
    wire        regwrite;
    wire [1:0]  result_src;
    wire        mem_write;
    wire [2:0]  load_store;
    wire [1:0]  jump;
    wire [1:0]  branch;
    wire        upper_imm;
    wire [3:0]  alu_ctrl;
    wire        alu_src;
    wire [2:0]  imm_src;

    control_unit c1(
        .op(op),
        .funct3(funct3),
        .funct7(funct7),
        .regwrite(regwrite),
        .result_src(result_src),
        .mem_write(mem_write),
        .load_store(load_store),
        .jump(jump),
        .branch(branch),
        .upper_imm(upper_imm),
        .alu_ctrl(alu_ctrl),
        .alu_src(alu_src),
        .imm_src(imm_src)
    );

    function automatic integer factorial (input int a);
        begin
            if(a > 1) factorial = a * factorial(a-1);
            else      factorial = 1;
        end
    endfunction

    `ifdef TEST_WAV
        initial begin
            $dumpfile("testbuild/tb_control.vcd");
            $dumpvars(0, tb_control);
        end
    `endif

    integer seed, file, test_count, total_test;
    initial begin
        
        op_list[1] = 7'b0010011; 
        op_list[0] = 7'b0110011; 
        op_list[2] = 7'b0000011; 
        op_list[3] = 7'b0100011; 
        op_list[4] = 7'b1100011; 
        op_list[5] = 7'b1101111; 
        op_list[6] = 7'b1100111; 
        op_list[7] = 7'b0110111; 
        op_list[8] = 7'b0010111; 
        funct7_list[0]  = 7'b0000000;
        funct7_list[1]  = 7'b0100000;

        file = $fopen("test/controller_result.txt");

        #5;

        seed = 1;
        total_test = factorial(9);
        $fdisplay(file, "Total Number of Test: %7d\n", total_test);

        for(test_count = 1 ; test_count <= total_test ; test_count += 1) begin

            // Generates OpCodes, Funct3 and Funct7
            op_index = $urandom(seed) % 9;
            op = op_list[op_index[3:0]];
            funct7_index = $urandom(seed) % 2;
            case (op)
                7'b0110011: begin
                    funct3_buf = $urandom(seed) % 8;
                    funct3 = funct3_buf[2:0];
                    if   ((funct3 == 3'd0) || (funct3 == 3'd5))  funct7 = funct7_list[funct7_index[0]];
                    else                                funct7 = 7'd0;
                end
                7'b0010011: begin
                    funct3_buf = $urandom(seed) % 8;
                    funct3 = funct3_buf[2:0];
                    if   (funct3 == 3'd5)  funct7 = funct7_list[funct7_index[0]];
                    else                   funct7 = 7'd0;
                end
                7'b0000011: begin
                    funct3_buf = $urandom(seed) % 6;
                    funct3 = funct3_buf[2:0];
                    funct3 = (funct3 == 3'd3) ? 3'd0 : funct3;
                    funct7 = 7'd0;
                end
                7'b0100011: begin 
                    funct3_buf = $urandom(seed) % 3;
                    funct3 = funct3_buf[2:0];
                    funct7 = 7'd0;
                end
                7'b1100011: begin
                    funct3_buf = $urandom(seed) % 8;
                    funct3 = funct3_buf[2:0];
                    funct3 = (funct3 == 3'd2 || funct3 == 3'd3) ? 3'd0 : funct3;
                    funct7 = 7'd0;
                end
                default: begin 
                    funct3 = 3'd0;
                    funct7 = 7'd0;
                end
            endcase


            #1;

            // Checks the output of the control unit
            casez ({1'b0, op, 1'b0, funct3, 1'b0, funct7})
                // R-Type
                20'h33_0_00: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "add");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b0,   `ALU_ADD, 3'b000);
                end
                20'h33_0_20: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "sub");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b0,   `ALU_SUB, 3'b000);
                end
                20'h33_1_00: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "sll");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b0,   `ALU_SLL, 3'b000);
                end
                20'h33_2_00: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "slt");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b0,   `ALU_SLT, 3'b000);
                end
                20'h33_3_00: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "sltu");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b0,   `ALU_SLTU, 3'b000);
                end
                20'h33_4_00: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "xor");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b0,   `ALU_XOR, 3'b000);
                end
                20'h33_5_00: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "srl");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b0,   `ALU_SRL, 3'b000);
                end
                20'h33_5_20: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "sra");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b0,   `ALU_SRA, 3'b000);
                end
                20'h33_6_00: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "or");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b0,   `ALU_OR, 3'b000);
                end
                20'h33_7_00: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "and");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b0,   `ALU_AND, 3'b000);
                end

                // I-type
                20'h13_0_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "addi");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_ADD, 3'b000);
                end
                20'h13_1_00: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "slli");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_SLL, 3'b000);
                end
                20'h13_2_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "slti");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_SLT, 3'b000);
                end
                20'h13_3_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "sltiu");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_SLTU, 3'b000);
                end
                20'h13_4_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "xori");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_XOR, 3'b000);
                end
                20'h13_5_00: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "srli");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_SRL, 3'b000);
                end
                20'h13_5_20: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "srai");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_SRA, 3'b000);
                end
                20'h13_6_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "ori");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_OR , 3'b000);
                end
                20'h13_7_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "andi");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_AND, 3'b000);
                end

                // L-Type
                20'h03_0_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "lb");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b01,      1'b0,      3'b000,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_ADD, 3'b000);
                end
                20'h03_1_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "lh");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b01,      1'b0,      3'b001,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_ADD, 3'b000);
                end
                20'h03_2_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "lw");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b01,      1'b0,      3'b010,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_ADD, 3'b000);
                end
                20'h03_4_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "lbu");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b01,      1'b0,      3'b011,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_ADD, 3'b000);
                end
                20'h03_5_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "lhu");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b01,      1'b0,      3'b111,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_ADD, 3'b000);
                end

                // S-Type
                20'h23_0_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "sb");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b0,     2'b00,      1'b1,      3'b100,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_ADD, 3'b001);
                end
                20'h23_1_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "sh");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b0,     2'b00,      1'b1,      3'b101,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_ADD, 3'b001);
                end
                20'h23_2_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "sw");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b0,     2'b00,      1'b1,      3'b110,  2'b00, 2'b00,    1'b0,     1'b1,   `ALU_ADD, 3'b001);
                end

                // B-Type
                20'h63_0_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "beq");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b0,     2'b00,      1'b0,      3'b010,   2'b00, 2'b10,    1'b0,    1'b0,   `ALU_SUB, 3'b010);
                end
                20'h63_1_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "bne");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b0,     2'b00,      1'b0,      3'b010,   2'b00, 2'b11,    1'b0,    1'b0,   `ALU_SUB, 3'b010);
                end
                20'h63_4_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "blt");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b0,     2'b00,      1'b0,      3'b010,   2'b00, 2'b10,    1'b0,    1'b0,   `ALU_SLT, 3'b010);
                end
                20'h63_5_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "bge");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b0,     2'b00,      1'b0,      3'b010,   2'b00, 2'b11,    1'b0,    1'b0,   `ALU_SLT, 3'b010);
                end
                20'h63_6_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "bltu");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b0,     2'b00,      1'b0,      3'b010,   2'b00, 2'b10,    1'b0,    1'b0,   `ALU_SLTU, 3'b010);
                end
                20'h63_7_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "bgeu");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b0,     2'b00,      1'b0,      3'b010,   2'b00, 2'b11,    1'b0,    1'b0,   `ALU_SLTU, 3'b010);
                end

                // Jump
                20'h6F_?_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "jal");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b10,      1'b0,      3'b010,   2'b10, 2'b00,   1'b0,     1'b0,   `ALU_ADD, 3'b011);
                end
                20'h67_0_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "jalr");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b10,      1'b0,       3'b010,  2'b11, 2'b00,   1'b0,     1'b0,   `ALU_ADD, 3'b000);
                end

                // U-Type
                20'h37_?_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "lui");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,   2'b00, 2'b00,   1'b1,     1'b0,   `ALU_LUI, 3'b100);
                end
                20'h17_?_??: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "auipc");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, alu_ctrl, imm_src,
                                 1'b1,     2'b00,      1'b0,      3'b010,  2'b00, 2'b00,    1'b1,     1'b1,   `ALU_ADD, 3'b100);
                end

                default: $fdisplay(file, "op = %2h funct3 = %1h funct7 = %2h", op, funct3, funct7);

            endcase
        end

        $fdisplay(file, "\nTest Complete!");
        $fclose(file);

    end

endmodule