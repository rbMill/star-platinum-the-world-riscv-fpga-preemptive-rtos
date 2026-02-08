`ifdef VERILATOR
    `include "src/alu_operators/kogge.sv"
    `include "include/param.sv"
`endif 

import param::*;
module kogge_test;

    logic                  cin;
    logic [DWIDTH - 1 : 0] op_a, op_b, sum;
    logic [DWIDTH - 1 : 0] exp, act;

    bit new_input = 0;

    kogge #(DWIDTH) ks (.cin_i(cin),
                        .opa_i(op_a),
                        .opb_i(op_b),
                        .sum_o(sum));

    class randclass;
        rand bit                  cin;
        rand bit [DWIDTH - 1 : 0] op_a;
        rand bit [DWIDTH - 1 : 0] op_b;
    endclass //className

    randclass rndm = new();

    initial begin
        int count = 0;
        repeat (TESTNUM) begin
            void'(rndm.randomize());
            cin  = count < 20 ? 0: rndm.cin;
            op_a = count < 20 ? 0: rndm.op_a;
            op_b = count < 20 ? 0: rndm.op_b;
            #1;
            new_input = 1;
            exp = op_a + op_b + cin;
            act = sum;
            #1;
            new_input = 0;
            count++;
            assert (act == exp) begin
                `ifdef PASS
                    $display("Passed: %b %d %d : %d exp: %d", cin, op_a, op_b, act, exp);
                `endif
            end
            else   begin 
                $display("Test Failed\n");
                $display("%b %b %b : %b exp: %b", cin, op_a, op_b, act, exp);
                $display("%b %d %d : %d exp: %d", cin, op_a, op_b, act, exp);
                $error("TEST FAILED");
            end        
        end

        $display("TEST PASSED");
        $finish;

    end

    zero_c      : cover property (@(posedge new_input) op_a == 0);
    nonzero_c   : cover property (@(posedge new_input) op_a > 0);
    cin_c       : cover property (@(posedge new_input) cin == 1);

endmodule

