`timescale 1ns/100ps

module multopo_test;

    typedef enum logic[3:0] { 
        VEDIC,
        DADDA,
        WALLACE,
        WALLACE58,
        WALLACE58_UB2,
        WALLACE53_SB4,
        DADDA58,
        C42_58,
        DIV_DADDA58,
        DADDA58_UB16,
        OTHER
    } topology_t;

    `ifdef DADDA
        localparam topology_t MUL_TOPOLOGY = DADDA;
        localparam DWIDTH = 78;
    `elsif VEDIC
        localparam topology_t MUL_TOPOLOGY = VEDIC;
        localparam DWIDTH = 78;
    `elsif WALLACE
        localparam topology_t MUL_TOPOLOGY = WALLACE;
        localparam DWIDTH = 78;
    `elsif WALLACE58
        localparam topology_t MUL_TOPOLOGY = WALLACE58;
        localparam DWIDTH = 58;
    `elsif WALLACE58_UB2
        localparam topology_t MUL_TOPOLOGY = WALLACE58_UB2;
        localparam DWIDTH = 58;
    `elsif DADDA58
        localparam topology_t MUL_TOPOLOGY = DADDA58;
        localparam DWIDTH = 58;
    `elsif C42_58
        localparam topology_t MUL_TOPOLOGY = C42_58;
        localparam DWIDTH = 58;
    `elsif DIV_DADDA58
        localparam topology_t MUL_TOPOLOGY = DIV_DADDA58;
        localparam DWIDTH = 58;
    `elsif DADDA58_UB16
        localparam topology_t MUL_TOPOLOGY = DADDA58_UB16;
        localparam DWIDTH = 58;
    `elsif WALLACE53_SB4
        localparam topology_t MUL_TOPOLOGY = WALLACE53_SB4;
        localparam DWIDTH = 53;
    `else 
        localparam topology_t MUL_TOPOLOGY = OTHER;
        localparam DWIDTH = 32;
    `endif

    localparam NUMTEST = 2**15;

    // logic signed [  DWIDTH - 1 : 0] op_a, op_b;
    // logic [2*DWIDTH - 1 : 0] sum, carry;
    // logic signed [2*DWIDTH - 1 : 0] prod, exp, act;

    logic [  DWIDTH - 1 : 0] op_a, op_b;
    logic [2*DWIDTH - 1 : 0] sum, carry;
    logic [2*DWIDTH - 1 : 0] sum1, carry1;
    logic [2*DWIDTH - 1 : 0] prod, exp, act;

    // generate
    //     case (MUL_TOPOLOGY)
    //         DADDA: begin
    //             dadda78 dadda (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //         VEDIC: begin
    //             vedic #(DWIDTH) ved (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //         WALLACE: begin
    //             wallace78 wa (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //         DADDA58: begin
    //             dadda58_final wa (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //         C42_58: begin
    //             c42_58_final wa (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //         DIV_DADDA58: begin
    //             dadda58 wa (.x(op_a), .y(op_b), .z0(sum), .z1(carry));
    //             kogge #(116) adder (.opa_i(sum), .opb_i(carry), .cin_i(0), .sum_o(prod));
    //         end
    //         WALLACE58: begin
    //             wallace58_final wa (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //         WALLACE58_UB2: begin
    //             wallace58_UB2_final wa (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //         WALLACE53_SB4: begin
    //             wallace53_SB4_final wa (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //         DADDA58_UB16: begin
    //             dadda58_UB16_final wa (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //         OTHER: begin
    //             dadda32_final dut (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //         default: begin
    //             dadda32_final dut (.opa_i(op_a), .opb_i(op_b), .prod_o(prod));
    //         end
    //     endcase
    // endgenerate

    class randclass;
        rand bit [  DWIDTH - 1 : 0] op_a;
        rand bit [  DWIDTH - 1 : 0] op_b;
             bit [2*DWIDTH - 1 : 0] exp;
        // rand bit signed [  DWIDTH - 1 : 0] op_a;
        // rand bit signed [  DWIDTH - 1 : 0] op_b;
        //      bit signed [2*DWIDTH - 1 : 0] exp;

        function void post_randomize();
            exp = op_a * op_b;
            // $display(exp);
        endfunction

        // constraint little {
        //     op_a < 10;
        //     op_b < 10;
        // }

    endclass //className

    randclass rndm = new();

    // dadda58_csa16 wa (.opa_i(rndm.op_a), .opb_i(rndm.op_b), .sum_o(sum), .carry_o(carry));
    // dadda58_csa8 wa (.opa_i(rndm.op_a), .opb_i(rndm.op_b), .sum_o(sum), .carry_o(carry));
    // dadda58_csa wa (.opa_i(rndm.op_a), .opb_i(rndm.op_b), .sum_o(sum), .carry_o(carry));
    // wallace58_csa wa (.opa_i(rndm.op_a), .opb_i(rndm.op_b), .sum_o(sum), .carry_o(carry));
    dadda58 wa (.opa_i(rndm.op_a), .opb_i(rndm.op_b), .sum_o(sum), .carry_o(carry));
    kogge #(116) adder (.opa_i(sum), .opb_i(carry), .cin_i(0), .sum_o(prod));
    // wallace53_SB4_final wa (.opa_i(rndm.op_a), .opb_i(rndm.op_b), .prod_o(prod));

    initial begin

        repeat (NUMTEST) begin
            void'(rndm.randomize());
            // op_a = DWIDTH'({(DWIDTH/32){$urandom}});
            // op_b = DWIDTH'({(DWIDTH/32){$urandom}});
            #1;
            // exp = op_a * op_b;
            act = prod;
            assert (act == rndm.exp) begin
                `ifdef PASS
                    $display("Passed: %d %d : %d exp: %d", op_a, op_b, act, exp);
                `endif
            end
            else   begin 
                $display("Test Failed\n");
                $display("%d %d : %d exp: %d", rndm.op_a, rndm.op_b, act, rndm.exp);
                // $display("%d %d : %d exp: %d", op_a, op_b, act, exp);
                $display("%b", act);
                $error("\n\nIncorrect Output\n\n");
            end

        end

            $display("Passed: %d %d : %d exp: %d", rndm.op_a, rndm.op_b, act, rndm.exp);
            $display("TEST PASSED");
            #1;
            $finish;

    end

endmodule

