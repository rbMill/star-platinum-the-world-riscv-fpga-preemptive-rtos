`include "src/alu_operators/kogge_stone.sv"

module kogge_stone_test;

    localparam DWIDTH = 32;
    logic [DWIDTH - 1 : 0] op_a, op_b, sum;
    logic [DWIDTH - 1 : 0] exp, act;

    kogge_stone ks (.*);

    initial begin
        repeat (2**24) begin
            op_a = $urandom;
            op_b = $urandom;
            #1;
            exp = op_a + op_b;
            act = sum;
            assert (act == exp) begin
                $display("Passed: %d %d : %d exp: %d", op_a, op_b, act, exp);
            end
            else   begin 
                $display("Test Failed\n");
                $display("%d %d : %d exp: %d", op_a, op_b, act, exp);
                $finish;
            end
        
        end
    end

endmodule

