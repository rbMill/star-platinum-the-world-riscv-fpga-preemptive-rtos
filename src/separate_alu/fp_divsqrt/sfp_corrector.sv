module sfp_corrector #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic              isDouble_i,
    input   logic [ 0:-MWIDTH] quo_i,           
    input   logic [ 1:     -1] whichQuo_i,
    output  logic [ 0:-MWIDTH] quo_o            // Contains Int Rem
);
    
    // CSA SIGNALS
    logic [ 0:-MWIDTH] csa_opa;
    logic [ 0:-MWIDTH] csa_opb;
    logic [ 0:-MWIDTH] csa_opc;
    logic [ 0:-MWIDTH] csa_sum;
    logic [ 0:-MWIDTH] csa_carry;

    // KOGGE SIGNALS
    logic [ 0:-MWIDTH] kogge_opa;
    logic [ 0:-MWIDTH] kogge_opb;
    logic [ 0:-MWIDTH] kogge_sum;

    always_comb begin : CSA_OPA                             // Quotient (Int or FP) or Rem (Int)
        if (isDouble_i) begin
            csa_opa = quo_i;
        end
        else begin
            csa_opa = {quo_i[0:-24], {29{whichQuo_i[1]}}};
        end
    end

    always_comb begin : CSA_OPB                             // 0 or +/- Den (for Rem) or -1 (for FP with CorrectQuo = quo - 1)
        csa_opb = {(1+MWIDTH){whichQuo_i[-1]}};
    end

    always_comb begin : CSA_OPC                             // +1 or +2 for 2's Complement OR +1 for FP with CorrectQuo = Quo + 1
        csa_opc = whichQuo_i[1];
    end

    csa #(1+MWIDTH) csa (
        .opa_i(csa_opa),
        .opb_i(csa_opb),
        .opc_i(csa_opc),
        .sum_o(csa_sum),
        .carry_o(csa_carry)
    );

    always_comb begin : KOGGE_OPA
        kogge_opa = csa_sum;
    end

    always_comb begin : KOGGE_OPB
        kogge_opb = csa_carry << 1;
    end

    kogge #(1+MWIDTH) kogge (
        .opa_i(kogge_opa),
        .opb_i(kogge_opb),
        .cin_i(0),
        .sum_o(quo_o)
    );

endmodule
