`ifdef VERILATOR
    `include "src/alu_operators/magcomp.sv"
    `include "include/param.sv"
`endif

import param::*;
module magcomp_test;

    logic [DWIDTH - 1 : 0] op_a, op_b;
    logic                  gt, lt, eq;
    logic                  x_gt, x_lt, x_eq;

    bit new_input = 0;

    magcomp #(DWIDTH) mc (  .opa_i(op_a),
                            .opb_i(op_b),
                            .gt_o(gt),
                            .lt_o(lt),
                            .eq_o(eq)
                            );

    class randclass;
        rand bit                            mode;
        rand bit unsigned [DWIDTH - 1 : 0]  op_a;
        rand bit unsigned [DWIDTH - 1 : 0]  op_b;
             int                            rand_count;
        
        function void post_randomize();
            if (rand_count inside {[0:20]}) begin
                op_a = 0;
                op_b = 0;
            end
            else if (rand_count inside {[21:40]}) begin
                op_a = 0;
            end
            else if (rand_count inside {[41:60]}) begin
                op_b = 0;
            end
            rand_count++;
            rand_count = rand_count % TESTNUM;
            
        endfunction

        function void GetExpected(  output bit x_gt,
                                    output bit x_lt,
                                    output bit x_eq);
            
            if (op_a == op_b) begin
                x_gt = 0;
                x_lt = 0;
                x_eq = 1;
            end
            else if (op_a > op_b) begin
                x_gt = 1;
                x_lt = 0;
                x_eq = 0;
            end
            else begin
                x_gt = 0;
                x_lt = 1;
                x_eq = 0;
            end
            
        endfunction

    endclass //className

    randclass rndm = new();

    initial begin
        int count = 0;
        repeat (TESTNUM) begin
            void'(rndm.randomize());
            
            op_a = rndm.op_a;
            op_b = rndm.op_b;
            #1;
            new_input = 1;
            rndm.GetExpected(x_gt, x_lt, x_eq);
            #1;
            new_input = 0;
            count++;
            assert ((gt == x_gt) && (lt == x_lt) && (eq == x_eq)) begin
                `ifdef PASS
                    $display("Passed: %d %d : %b exp: %b", op_a, op_b, {gt, lt, eq}, {x_gt, x_lt, x_eq});
                `endif
            end
            else   begin 
                $display("Test Failed\n");
                $display("Failed: %d %d : %b exp: %b", op_a, op_b, {gt, lt, eq}, {x_gt, x_lt, x_eq});
                $error("TEST FAILED");
            end        
        end

        $display("TEST PASSED");
        $finish;

    end

    zeroA_c      : cover property (@(posedge new_input) op_a == 0);
    nonzeroA_c   : cover property (@(posedge new_input) op_a > 0);
    zeroB_c      : cover property (@(posedge new_input) op_b == 0);
    nonzeroB_c   : cover property (@(posedge new_input) op_b > 0);
    allzero_c    : cover property (@(posedge new_input) ((op_a == 0) && (op_b == 0)));

endmodule

