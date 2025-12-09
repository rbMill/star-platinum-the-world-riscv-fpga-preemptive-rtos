`include "src/alu_operators/kogge_stone.sv"

module kogge_stone_test;

    localparam DWIDTH = 106;
    localparam NUMTEST = 2**4;
    logic [DWIDTH - 1 : 0] op_a, op_b, sum;
    logic [DWIDTH - 1 : 0] exp, act;

    kogge_stone #(DWIDTH) ks (.*);

    initial begin
        repeat (NUMTEST) begin
            op_a = DWIDTH'({4{$urandom}});
            op_b = DWIDTH'({4{$urandom}});
            #1;
            exp = op_a + op_b;
            act = sum;
            #1;
            assert (act == exp) begin
                // $display("Passed: %h %h : %h exp: %h", op_a, op_b, act, exp);
            end
            else   begin 
                $display("Test Failed\n");
                $display("%h %h : %h exp: %h", op_a, op_b, act, exp);
                $finish;
            end        
        end

        $display("TEST PASSED");
        $finish;

    end

endmodule

