`ifdef VERILATOR
    `include "src/alu_operators/dadda78.sv"
    `include "src/alu_operators/braun.sv"
    `include "src/alu_operators/vedic.sv"
`endif 

`timescale 1ns/100ps

module multopo_test;

    typedef enum logic[2:0] { 
        BRAUN1, 
        BRAUN2,
        VEDIC,
        DADDA,
        WALLACE
    } topology_t;

    localparam topology_t MUL_TOPOLOGY = DADDA;
    localparam DWIDTH = 78;
    localparam NUMTEST = 2**24;
    logic [  DWIDTH - 1 : 0] op_a, op_b;
    logic [2*DWIDTH - 1 : 0] prod, exp, act;

    generate
        case (MUL_TOPOLOGY)
            BRAUN1: begin
                braun braun (.*);
            end
            DADDA: begin
                dadda78 dadda (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
            end
            VEDIC: begin
                vedic #(DWIDTH) ved (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
            end
            WALLACE: begin
                wallace78 wa (.*);
            end
        endcase
    endgenerate


    initial begin

        repeat (NUMTEST) begin
            op_a = DWIDTH'({(DWIDTH/32){$urandom}});
            op_b = DWIDTH'({(DWIDTH/32){$urandom}});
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

