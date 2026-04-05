import param::*;
module csa_test;

    logic [DWIDTH - 1 : 0] op_a, op_b, op_c;
    logic [DWIDTH - 1 : 0] sum_o, carry_o;
    logic [DWIDTH     : 0] exp, act;

    bit new_input = 0;

    csa #(DWIDTH) csa (.opc_i(op_c),
                        .opa_i(op_a),
                        .opb_i(op_b),
                        .sum_o(sum_o),
                        .carry_o(carry_o));

    kogge #(DWIDTH + 1) ks (.cin_i(0),
                            .opa_i(sum_o),
                            .opb_i(carry_o << 1),
                            .sum_o(act));

    class randclass;
        rand bit [DWIDTH - 1 : 0] op_a;
        rand bit [DWIDTH - 1 : 0] op_b;
        rand bit [DWIDTH - 1 : 0] op_c;
    endclass //className

    randclass rndm = new();

    initial begin
        int count = 0;
        repeat (TESTNUM) begin
            void'(rndm.randomize());
            op_c = count < 20 ? 0: rndm.op_c;
            op_a = count < 20 ? 0: rndm.op_a;
            op_b = count < 20 ? 0: rndm.op_b;
            #1;
            new_input = 1;
            exp = op_a + op_b + op_c;
            #1;
            new_input = 0;
            count++;
            assert (act == exp) begin
                `ifdef PASS
                    $display("Passed: %b %d %d : %d exp: %d", op_c, op_a, op_b, act, exp);
                `endif
            end
            else   begin 
                $display("Test Failed\n");
                $display("%b %b %b : %b exp: %b", op_c, op_a, op_b, act, exp);
                $display("%d %d %d : %d exp: %d", op_c, op_a, op_b, act, exp);
                $error("TEST FAILED");
            end        
        end

        $display("TEST PASSED");
        $finish;

    end

    // zero_c      : cover property (@(posedge new_input) op_a == 0);
    // nonzero_c   : cover property (@(posedge new_input) op_a > 0);
    // op_c_c       : cover property (@(posedge new_input) op_c == 1);

endmodule

