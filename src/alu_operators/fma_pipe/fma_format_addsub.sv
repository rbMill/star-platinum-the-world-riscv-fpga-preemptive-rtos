`ifdef VERILATOR
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/magcomp.sv"
`endif

module fma_format_addsub (
    input   logic          signa_i,
    input   logic          signb_i,
    input   logic [0:-107] manta_i,
    input   logic [0:-107] mantb_i,
    input   logic [4:   0] ctrl_i,
    output  logic [1:-107] mant_o,
    output  logic          manta_lt_mantb_o,
    output  logic          manta_eq_mantb_o
);
    
    logic isInt;
    always_comb begin
        isInt = ~|ctrl_i[4:2];
    end

    logic isNegSignedMul;
    always_comb begin
        isNegSignedMul = ctrl_i[4:2] == 3'b010 && ~&ctrl_i[1:0] && signa_i;  // Converts Unsigned Product to Signed
    end

    logic int_sub_mode;
    always_comb begin
        int_sub_mode = isInt && ctrl_i[0];
    end

    logic fp_sub_mode;
    always_comb begin
        fp_sub_mode  = !isInt && ((~|ctrl_i[4:3] && ctrl_i[0] && (signa_i ~^ signb_i)) || (~|ctrl_i[4:3] && !ctrl_i[0] && (signa_i ^ signb_i))); 
    end

    magcomp #(109) mantissa_comparator (.opa_i(manta_i),
                                        .opb_i(mantb_i),
                                        .lt_o(manta_lt_mantb_o),
                                        .eq_o(manta_eq_mantb_o));

    logic getcomplement_a;
    logic getcomplement_b;
    always_comb begin
        getcomplement_a = ( manta_lt_mantb_o && fp_sub_mode) || isNegSignedMul;
        getcomplement_b = (!manta_lt_mantb_o && fp_sub_mode) || int_sub_mode;
    end

    logic [1 : -107] comp_opa;
    logic [1 : -107] comp_opb;
    always_comb begin
        comp_opa = {109{getcomplement_a}} ^ {1'b0, manta_i};
        comp_opb = {109{getcomplement_b}} ^ {1'b0, mantb_i};
    end

    kogge #(109) addsub (.opa_i(comp_opa),
                         .opb_i(comp_opb),
                         .cin_i(int_sub_mode || fp_sub_mode || isNegSignedMul),
                         .sum_o(mant_o));

endmodule