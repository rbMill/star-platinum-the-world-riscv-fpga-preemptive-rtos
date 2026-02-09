`ifdef VERILATOR
    `include "src/alu_operators/addsub.sv"
    `include "include/param.sv"
`endif 

import param::*;
module addsub_test;

    logic                  mode;
    logic [DWIDTH - 1 : 0] op_a, op_b, out;
    logic [DWIDTH - 1 : 0] exp, act;

    bit new_input = 0;

    addsub #(DWIDTH) 
    adder_subtractor (
        .opa_i(op_a),
        .opb_i(op_b),
        .mode_i(mode),
        .out(out));

    class randclass;
        rand bit                         mode;
        rand bit signed [DWIDTH - 1 : 0] op_a;
        rand bit signed [DWIDTH - 1 : 0] op_b;
    endclass //className

    randclass rndm = new();

    initial begin
        int count = 0;
        repeat (TESTNUM) begin
            void'(rndm.randomize());
            mode = rndm.mode;
            op_a = count < 20 ? 0: rndm.op_a;
            op_b = count < 20 ? 0: rndm.op_b;
            #1;
            new_input = 1;
            exp = mode ? (op_a - op_b) : (op_a + op_b);
            act = out;
            #1;
            new_input = 0;
            count++;
            assert (act == exp) begin
                `ifdef PASS
                    $display("Passed: %b %d %d : %d exp: %d", mode, op_a, op_b, act, exp);
                `endif
            end
            else   begin 
                $display("Test Failed\n");
                $display("%b %b %b : %b exp: %b", mode, op_a, op_b, act, exp);
                $display("%b %d %d : %d exp: %d", mode, op_a, op_b, act, exp);
                $display("%b", adder_subtractor.opb_complement);
                $error("TEST FAILED");
            end        
        end

        $display("TEST PASSED");
        $finish;

    end

    zero_c      : cover property (@(posedge new_input) op_a == 0);
    nonzero_c   : cover property (@(posedge new_input) op_a > 0);
    mode_c      : cover property (@(posedge new_input) mode == 1);

endmodule

