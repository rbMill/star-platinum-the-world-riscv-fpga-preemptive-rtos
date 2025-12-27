`include "src/alu_operators/kogge.sv"
`include "test/packages/param.sv"

import param::*;
module kogge_test;

    logic                  cin;
    logic [DWIDTH - 1 : 0] op_a, op_b, sum;
    logic [DWIDTH - 1 : 0] exp, act;

    kogge #(DWIDTH) ks (.*);

    class randclass;
        rand bit                  cin;
        rand bit [DWIDTH - 1 : 0] op_a;
        rand bit [DWIDTH - 1 : 0] op_b;

        function new();
            
        endfunction //new()

    endclass //className

    randclass rndm = new();

    initial begin
        repeat (TESTNUM) begin
            void'(rndm.randomize());
            cin  = rndm.cin;
            op_a = rndm.op_a;
            op_b = rndm.op_b;
            #1;
            exp = op_a + op_b + cin;
            act = sum;
            #1;
            assert (act == exp) begin
                `ifdef PASS
                    $display("Passed: %b %d %d : %d exp: %d", cin, op_a, op_b, act, exp);
                `endif
            end
            else   begin 
                $display("Test Failed\n");
                $display("%b %d %d : %d exp: %d", cin, op_a, op_b, act, exp);
                $finish;
            end        
        end

        $display("TEST PASSED");
        $finish;

    end

endmodule

