`timescale 1ns/1ps

// Self-checking test for src/alu_operators/logic_op.sv (also uses b_shift.sv).
module tb_logic_op;

    logic [31:0] a, b, out, expected;
    logic [ 2:0] ctrl;
    integer      checks = 0;
    integer      errors = 0;
    integer      op, sh, p, n;
    logic [31:0] pattern [0:7];

    logic_op dut (.opa_i(a), .opb_i(b), .ctrl_i(ctrl), .out(out));

    // Drive one case, wait for the logic to settle, compare.
    task check(input [2:0] c, input [31:0] x, input [31:0] y, input [31:0] want);
        begin
            ctrl = c;  a = x;  b = y;  expected = want;
            #10;
            checks = checks + 1;
            if (out !== expected) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("FAIL t=%0t ctrl=%0d a=%h b=%h out=%h expected=%h",
                             $time, ctrl, a, b, out, expected);
            end
        end
    endtask

    // What the RISC-V instruction should give. Shifts use only b[4:0].
    function [31:0] model(input [2:0] c, input [31:0] x, input [31:0] y);
        reg signed [31:0] sx;
        begin
            sx = x;
            case (c)
                3'd0:    model = x ^ y;
                3'd1:    model = x | y;
                3'd2:    model = x & y;
                3'd3:    model = x << y[4:0];
                3'd4:    model = x >> y[4:0];
                3'd5:    model = sx >>> y[4:0];
                default: model = 32'd0;
            endcase
        end
    endfunction

    initial begin
        // Part 1: answers worked out by hand. Read these in the waveform.
        check(3'd0, 32'h0000_00F0, 32'h0000_00FF, 32'h0000_000F); // XOR
        check(3'd1, 32'h0000_00F0, 32'h0000_000F, 32'h0000_00FF); // OR
        check(3'd2, 32'h0000_00F0, 32'h0000_00FF, 32'h0000_00F0); // AND
        check(3'd3, 32'h0000_0001, 32'd4,         32'h0000_0010); // SLL
        check(3'd4, 32'h8000_0000, 32'd4,         32'h0800_0000); // SRL: fills with 0
        check(3'd5, 32'h8000_0000, 32'd4,         32'hF800_0000); // SRA: copies the sign
        check(3'd3, 32'h0000_0001, 32'd33,        32'h0000_0002); // 33 acts as 1
        check(3'd6, 32'hFFFF_FFFF, 32'hFFFF_FFFF, 32'h0000_0000); // unused code
        check(3'd7, 32'hFFFF_FFFF, 32'hFFFF_FFFF, 32'h0000_0000); // unused code

        // Part 2: every operation, every shift amount, eight patterns.
        pattern[0] = 32'h0000_0000;  pattern[1] = 32'hFFFF_FFFF;
        pattern[2] = 32'h8000_0000;  pattern[3] = 32'h7FFF_FFFF;
        pattern[4] = 32'h0000_0001;  pattern[5] = 32'hAAAA_AAAA;
        pattern[6] = 32'h5555_5555;  pattern[7] = 32'h1234_5678;
        for (op = 0; op < 8; op = op + 1)
            for (sh = 0; sh < 32; sh = sh + 1)
                for (p = 0; p < 8; p = p + 1)
                    check(op[2:0], pattern[p], sh, model(op[2:0], pattern[p], sh));

        // Part 3: random operands.
        for (n = 0; n < 10000; n = n + 1) begin
            a = $urandom;  b = $urandom;  op = n % 8;
            check(op[2:0], a, b, model(op[2:0], a, b));
        end

        if (errors == 0) $display("PASS: %0d checks, 0 errors", checks);
        else             $display("FAIL: %0d checks, %0d errors", checks, errors);
        $finish;
    end

endmodule
