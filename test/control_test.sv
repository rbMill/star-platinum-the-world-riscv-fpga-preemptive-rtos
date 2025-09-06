`include "src/control.v"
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
        input       exp_regwrite,
        input [1:0] exp_result_src,
        input       exp_mem_write,
        input [2:0] exp_load_store,
        input [1:0] exp_jump,
        input [1:0] exp_branch,
        input       exp_upper_imm,
        input       exp_alu_src
    );
        begin
            assert (
                    ({regwrite, result_src, mem_write, jump, branch, upper_imm,alu_src} 
                    == {exp_regwrite, exp_result_src, exp_mem_write, exp_jump, exp_branch, exp_upper_imm, exp_alu_src})
                    && (load_store === exp_load_store)
                    )
                    begin
                        $fdisplay(file, "Passed");
                    end
            else begin
                $fdisplay(file, "Failed");
                $error("\nTest Failed");
                $fdisplay(file, "regwrite   : Act = %3b , Exp = %3b", regwrite, exp_regwrite);
                $fdisplay(file, "result_src : Act = %3b , Exp = %3b", result_src, exp_result_src);
                $fdisplay(file, "mem_write  : Act = %3b , Exp = %3b", mem_write, exp_mem_write);
                $fdisplay(file, "load_store : Act = %3b , Exp = %3b", load_store, exp_load_store);
                $fdisplay(file, "jump       : Act = %3b , Exp = %3b", jump, exp_jump);
                $fdisplay(file, "branch     : Act = %3b , Exp = %3b", branch, exp_branch);
                $fdisplay(file, "upper_imm  : Act = %3b , Exp = %3b", upper_imm, exp_upper_imm);
                $fdisplay(file, "alu_src    : Act = %3b , Exp = %3b", alu_src, exp_alu_src);
                $fclose(file);
                $finish(1);
            end 
        end
    endtask

    reg [6:0] op_list [0:8];
    reg [6:0] op;
    reg [2:0] funct3 = 3'd0;
    reg [6:0] funct7 = 7'd0;
    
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
        
        op_list[0] <= 7'b0110011; 
        op_list[1] <= 7'b0010011; 
        op_list[2] <= 7'b0000011; 
        op_list[3] <= 7'b0100011; 
        op_list[4] <= 7'b1100011; 
        op_list[5] <= 7'b1101111; 
        op_list[6] <= 7'b1100111; 
        op_list[7] <= 7'b0110111; 
        op_list[8] <= 7'b0010111; 
        
        file = $fopen("test/controller_result.txt");

        #5;

        seed = 1;
        total_test = factorial(5);
        $fdisplay(file, "Total Number of Test: %7d\n", total_test);

        for(test_count = 1 ; test_count <= total_test ; test_count += 1) begin

            op = op_list[$urandom(seed) % 9];
            #1;
            case (op)
                7'b0110011: begin 
                    $fwrite(file , "%7d : %6s -> ", test_count, "R-Type");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, 
                                1'b1,     2'b00,      1'b0,        3'bZ,    2'b00, 2'b00,    1'b0,     1'b0);
                end
                7'b0010011: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "I-Type");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, 
                                1'b1,     2'b00,      1'b0,        3'bZ,    2'b00, 2'b00,    1'b0,     1'b1);
                end
                7'b0000011: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "L-Type");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, 
                                1'b1,     2'b01,      1'b0,       3'b000,    2'b00, 2'b00,    1'b0,     1'b1);
                end
                7'b0100011: begin 
                    $fwrite(file , "%7d : %6s -> ", test_count, "S-Type");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, 
                                 1'b0,     2'b00,      1'b1,      3'b100,  2'b00, 2'b00,    1'b0,     1'b1);
                end
                7'b1100011: begin 
                    $fwrite(file , "%7d : %6s -> ", test_count, "B-Type");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, 
                                 1'b0,     2'b00,      1'b0,       3'bZ,    2'b00, 2'b10,    1'b0,     1'b0);
                end
                7'b1101111: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "JAL");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, 
                                 1'b1,     2'b10,      1'b0,       3'bZ,    2'b10, 2'b00,    1'b0,     1'b0);
                end
                7'b1100111: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "JALR");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, 
                                 1'b1,     2'b10,      1'b0,       3'bZ,    2'b11, 2'b00,    1'b0,     1'b0);
                end
                7'b0110111: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "LUI");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, 
                                 1'b1,     2'b00,      1'b0,       3'bZ,    2'b00, 2'b00,    1'b1,     1'b0);
                end
                7'b0010111: begin
                    $fwrite(file , "%7d : %6s -> ", test_count, "AUIPC");
                    expect_out(regwrite, result_src, mem_write, load_store, jump, branch, upper_imm, alu_src, 
                                 1'b1,     2'b00,      1'b0,       3'bZ,    2'b00, 2'b00,    1'b1,     1'b1);
                end
            endcase
        end

        $fclose(file);

    end

endmodule