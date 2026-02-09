`ifdef VERILATOR
    `include "src/alu_operators/wallace.sv"
`endif 

`timescale 1ns/100ps

module wallace_test;

    localparam DWIDTH = 53;
    localparam NUMTEST = 2**24;
    logic [  DWIDTH - 1 : 0] op_a, op_b;
    logic [2*DWIDTH - 1 : 0] prod, exp, act;

    wallace wa (.opa_i(op_a),
                .opb_i(op_b),
                .prod_o(prod));

    initial begin

        repeat (NUMTEST) begin
            op_a = DWIDTH'({$urandom,$urandom});
            op_b = DWIDTH'({$urandom,$urandom});
            #1;
            exp = op_a * op_b;
            act = prod;
            assert (act === exp) begin
                // $display("Passed: %d %d : %d exp: %d", op_a, op_b, act, exp);
            end
            else   begin 
                $display("Test Failed\n");
                $display("%d %d : %d exp: %d", op_a, op_b, act, exp);
                $display("%b", act);
                $finish;
            end

        end

            $display("Passed: %d %d : %d exp: %d", op_a, op_b, act, exp);
            $display("TEST PASSED");
            #1;
            $finish;

    end

endmodule

