module sfp_den_mul #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic [ 1:                    -1] whichQuo_i,
    input   logic [ 2:                     0] mode_i,
    input   logic [ 1:   -(MWIDTH+GRS_WIDTH)] mul_ai,
    input   logic [ 1:   -(MWIDTH+GRS_WIDTH)] mul_bi,           // Contains the quotient as well after the last iteration
    input   logic [ 3: -2*(MWIDTH+GRS_WIDTH)] add_ai,           // DenMul 53_24
    input   logic [ 3: -2*(MWIDTH+GRS_WIDTH)] add_bi,           // DenMul 55_26
    input   logic [ 3: -2*(MWIDTH+GRS_WIDTH)] rem_i,
    output  logic [ 3: -2*(MWIDTH+GRS_WIDTH)] out_o,
    output  logic                             lt_o,
    output  logic                             eq_o
);
    
    /**************************************************************************
                                      MODES

        0, 1 - Multiply
        2    - Quotient Decider (Mode 1)
        3    - Quotient Corrector / Sign Corrector (DONE)
    **************************************************************************/

    // MULTIPLIER SIGNALS
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] dadda_sum;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] dadda_carry;

    // 1'S COMPLEMENTED MULTIPLIER SIGNALS
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] onescomp_dadda_sum;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] onescomp_dadda_carry;

    // CSA INPUTS
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa_a;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa_b;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa_c;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa_d;

    // CARRY 
    logic [2:0] carry;

    // CSA1 AND CSA2 OUTPUTS
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_sum;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_carry;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa2_sum;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa2_carry;

    dadda58 mul (
        .opa_i(mul_ai),
        .opb_i(mul_bi),
        .sum_o(dadda_sum),
        .carry_o(dadda_carry)
    );

    // dadda58_csa16 mul (
    //     .opa_i(mul_ai),
    //     .opb_i(mul_bi),
    //     .sum_o(dadda_sum),
    //     .carry_o(dadda_carry)
    // );

    // dadda58_csa8 mul (
    //     .opa_i(mul_ai),
    //     .opb_i(mul_bi),
    //     .sum_o(dadda_sum),
    //     .carry_o(dadda_carry)
    // );

    // dadda58_csa mul (
    //     .opa_i(mul_ai),
    //     .opb_i(mul_bi),
    //     .sum_o(dadda_sum),
    //     .carry_o(dadda_carry)
    // );

    // wallace58_csa mul (
    //     .opa_i(mul_ai),
    //     .opb_i(mul_bi),
    //     .sum_o(dadda_sum),
    //     .carry_o(dadda_carry)
    // );

    // wallace58 mul (
    //     .x(mul_ai),
    //     .y(mul_bi),
    //     .z0(dadda_sum),
    //     .z1(dadda_carry)
    // );

    // dadda58 mul (
    //     .x(mul_ai),
    //     .y(mul_bi),
    //     .z0(dadda_sum),
    //     .z1(dadda_carry)
    // );
    

    always_comb begin : ONES_COMPLEMENTER_DADDA
        onescomp_dadda_sum   = {(4 + 2*(MWIDTH+GRS_WIDTH)){(mode_i == 2)}} ^ dadda_sum;
        onescomp_dadda_carry = {(4 + 2*(MWIDTH+GRS_WIDTH)){(mode_i == 2)}} ^ dadda_carry;
    end

    always_comb begin : CSA1_INPUT_A
        case (mode_i)
            3       : csa_a = rem_i;
            default : csa_a = onescomp_dadda_sum;
        endcase
    end

    always_comb begin : CSA1_INPUT_B
        case (mode_i)
            3       : csa_b = add_bi;
            default : csa_b = onescomp_dadda_carry;
        endcase
    end

    always_comb begin : CSA1_INPUT_C
        case (mode_i)
            default : csa_c = add_ai;
        endcase
    end

    always_comb begin : CSA1_INPUT_D
        csa_d = add_bi;
    end

    always_comb begin : CARRY
        carry[2] = ((mode_i == 2) || (mode_i == 3 && whichQuo_i[1]));
        carry[1] =  (mode_i == 2) || (mode_i == 3);
        carry[0] =  (mode_i == 2);
    end

    csa #(4 + 2*(MWIDTH+GRS_WIDTH)) csa1 (
        .opa_i(csa_a),
        .opb_i(csa_b),
        .opc_i(csa_c),
        .sum_o(csa1_sum),
        .carry_o(csa1_carry)
    );

    csa #(4 + 2*(MWIDTH+GRS_WIDTH)) csa2 (
        .opa_i(csa1_sum),
        .opb_i({csa1_carry, carry[2]}),
        .opc_i(csa_d),
        .sum_o(csa2_sum),
        .carry_o(csa2_carry)
    );

    kogge #(4 + 2*(MWIDTH+GRS_WIDTH)) adder (
        .opa_i(csa2_sum),
        .opb_i({csa2_carry, carry[1]}),
        .cin_i(carry[0]),
        .sum_o(out_o)
    );

    always_comb begin : LT_OUTPUT
        lt_o = out_o[1];
    end

    always_comb begin : EQ_OUTPUT
        eq_o = ~|out_o[1: -2*(MWIDTH+GRS_WIDTH)];
    end

endmodule
