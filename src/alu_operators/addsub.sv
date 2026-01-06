`ifdef VERILATOR
`include "src/alu_operators/kogge.sv"
`endif  

module addsub #(
    parameter DWIDTH = 32
) (
    input   logic               mode,   // 0 if addition, 1 if subtraction
    input   logic [DWIDTH-1:0]  op_a,
    input   logic [DWIDTH-1:0]  op_b,
    output  logic [DWIDTH-1:0]  out
);
    logic               cin;
    logic [DWIDTH-1:0]  op_b_complement;

    kogge #(DWIDTH) adder_subtractor (  .op_a(op_a),
                                        .op_b(op_b_complement),
                                        .cin(mode),
                                        .sum(out));

    always_comb begin   : ONES_COMPLEMENT
        op_b_complement = op_b ^ {DWIDTH{mode}};
    end                 : ONES_COMPLEMENT

endmodule