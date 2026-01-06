`ifdef VERILATOR
    `include "src/alu_operators/b_shift.sv"
`endif 

module logic_op (input logic [31:0] op_a, op_b,
                 input logic [2:0] ctrl,
                 output logic [31:0] out);

    logic [31:0] sll, srl, sra;

    //Shifters
    b_shift ll(    .in(op_a),
                    .s(op_b[4:0]),
                    .lr(0),
                    .m(0),
                    .out(sll));

    b_shift rl(    .in(op_a),
                    .s(op_b[4:0]),
                    .lr(1),
                    .m(0),
                    .out(srl));

    b_shift ra(    .in(op_a),
                    .s(op_b[4:0]),
                    .lr(1),
                    .m(1),
                    .out(sra));

    always_comb begin : LOGIC_OPERATIONS
        case (ctrl)
        3'd0: out = op_a ^ op_b;        // XOR
        3'd1: out = op_a | op_b;        // OR                        
        3'd2: out = op_a & op_b;        // AND
        3'd3: out = sll;                // SHIFT LEFT LOGICAL
        3'd4: out = srl;                // SHIFT RIGHT LOGICAL
        3'd5: out = sra;                // SHIFT RIGHT ARITHMETIC
        3'd6: out = 32'd0;              // NOP
        3'd7: out = 32'd0;              // NOP
        endcase
    end    
endmodule