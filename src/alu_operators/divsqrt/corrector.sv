module corrector #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic              isInt_i,
    input   logic              isDouble_i,
    input   logic              isRem_i,
    input   logic              int_sign_i,
    input   logic [ 0:-MWIDTH] quo_i,           
    input   logic [31:      0] rem_i,
    input   logic [31:      0] unnorm_den_i,
    input   logic [ 1:     -1] whichQuo_i,
    output  logic [ 0:-MWIDTH] quo_o            // Contains Int Rem
);
    
    logic [ 0:-MWIDTH] csa_opa;
    logic [ 0:-MWIDTH] csa_opb;
    logic [ 0:-MWIDTH] csa_opc;
    logic [ 0:-MWIDTH] csa_sum;
    logic [ 0:-MWIDTH] csa_carry;

    always_comb begin : CSA_OPA                             // Quotient (Int or FP) or Rem (Int)
        if (isRem_i) begin
            csa_opa = rem_i ^ {(1+MWIDTH){int_sign_i}};
        end
        else if (isDouble_i || (isInt_i && !isRem_i)) begin
            csa_opa = quo_i ^ {(1+MWIDTH){int_sign_i}};
        end
        else begin
            csa_opa = {quo_i[0:-24], {29{whichQuo_i[1]}}};
        end
    end

    always_comb begin : CSA_OPB                             // 0 or +/- Den (for Rem) or -1 (for FP with CorrectQuo = quo - 1)
        if (!isInt_i) begin
            csa_opb = {(1+MWIDTH){whichQuo_i[-1]}};
        end
        else if (!isRem_i && whichQuo_i[-1]) begin
            csa_opb = {(1+MWIDTH){!int_sign_i}};
        end
        else if (isRem_i && (whichQuo_i[1] || whichQuo_i[-1])) begin
            csa_opb = unnorm_den_i ^ {(1+MWIDTH){int_sign_i ^ whichQuo_i[1]}};
        end
        else begin
            csa_opb = 0;
        end
    end

    always_comb begin : CSA_OPC                             // +1 or +2 for 2's Complement OR +1 for FP with CorrectQuo = Quo + 1
        if (!isInt_i) begin
            csa_opc = whichQuo_i[1];
        end
        else if ((isInt_i && !whichQuo_i[-1])) begin
            csa_opc = (isRem_i && whichQuo_i[1]) || (whichQuo_i[1] ^ int_sign_i) ;
        end
        // else if ((!isRem_i && !whichQuo_i[-1]) || (isRem_i && (whichQuo_i[0] || whichQuo_i[1]))) begin
        //     csa_opc = (int_sign_i ^ (!isRem_i && whichQuo_i[1])) || (isRem_i && whichQuo_i[1]);
        // end
        else if (isRem_i && whichQuo_i[-1]) begin
            csa_opc = int_sign_i << 1;
        end
        else begin
            csa_opc = 0;
        end
    end

    csa #(1+MWIDTH) csa (
        .opa_i(csa_opa),
        .opb_i(csa_opb),
        .opc_i(csa_opc),
        .sum_o(csa_sum),
        .carry_o(csa_carry)
    );

    logic [ 0:-MWIDTH] kogge_opa;
    logic [ 0:-MWIDTH] kogge_opb;
    logic [ 0:-MWIDTH] kogge_sum;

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
