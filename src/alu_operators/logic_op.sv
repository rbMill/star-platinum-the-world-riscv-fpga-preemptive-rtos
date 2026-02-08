`ifdef VERILATOR
    `include "src/alu_operators/b_shift.sv"
`endif 

module logic_op (input logic [31:0] opa_i, opb_i,
                 input logic [2:0] ctrl_i,
                 output logic [31:0] out);

    logic [31:0] sll, srl, sra;

    //Shifters
    b_shift ll(    .in(opa_i),
                    .s(opb_i[4:0]),
                    .lr(0),
                    .m(0),
                    .out(sll));

    b_shift rl(    .in(opa_i),
                    .s(opb_i[4:0]),
                    .lr(1),
                    .m(0),
                    .out(srl));

    b_shift ra(    .in(opa_i),
                    .s(opb_i[4:0]),
                    .lr(1),
                    .m(1),
                    .out(sra));

    always_comb begin : LOGIC_OPERATIONS
        case (ctrl_i)
        3'd0: out = opa_i ^ opb_i;        // XOR
        3'd1: out = opa_i | opb_i;        // OR                        
        3'd2: out = opa_i & opb_i;        // AND
        3'd3: out = sll;                // SHIFT LEFT LOGICAL
        3'd4: out = srl;                // SHIFT RIGHT LOGICAL
        3'd5: out = sra;                // SHIFT RIGHT ARITHMETIC
        3'd6: out = 32'd0;              // NOP
        3'd7: out = 32'd0;              // NOP
        endcase
    end    
endmodule