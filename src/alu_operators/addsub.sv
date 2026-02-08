`ifdef VERILATOR
`include "src/alu_operators/kogge.sv"
`endif  

module addsub #(
    parameter DWIDTH = 32
) (
    input   logic               mode_i,   // 0 if addition, 1 if subtraction
    input   logic [DWIDTH-1:0]  opa_i,
    input   logic [DWIDTH-1:0]  opb_i,
    output  logic [DWIDTH-1:0]  out
);
    logic               cin;
    logic [DWIDTH-1:0]  opb_complement;

    kogge #(DWIDTH) adder_subtractor (  .opa_i(opa_i),
                                        .opb_i(opb_complement),
                                        .cin_i(mode_i),
                                        .sum_o(out));

    always_comb begin   : ONES_COMPLEMENT
        opb_complement = opb_i ^ {DWIDTH{mode_i}};
    end                 : ONES_COMPLEMENT

endmodule