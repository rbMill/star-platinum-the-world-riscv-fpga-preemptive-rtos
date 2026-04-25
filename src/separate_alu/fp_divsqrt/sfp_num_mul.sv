module sfp_num_mul #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic [ 1:                    -1] whichQuo_i,
    input   logic [ 2:                     0] mode_i,
    input   logic [ 1:   -(MWIDTH+GRS_WIDTH)] mul_ai,
    input   logic [ 1:   -(MWIDTH+GRS_WIDTH)] mul_bi,           // Contains the quotient as well after the last iteration
    input   logic [ 3: -2*(MWIDTH+GRS_WIDTH)] add_ai,           // NumMul 53_24
    input   logic [ 3: -2*(MWIDTH+GRS_WIDTH)] add_bi,           // NumMul 54_25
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

    // CSA SIGNALS
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_a;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_b;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_c;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_sum;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_carry;

    // CARRY SIGNAL
    logic [1:0] carry;

    dadda58 mul (
        .opa_i(mul_ai),
        .opb_i(mul_bi),
        .sum_o(dadda_sum),
        .carry_o(dadda_carry)
    );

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
    
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] onescomp_dadda_sum;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] onescomp_dadda_carry;
    always_comb begin : ONES_COMPLEMENTER_DADDA
        onescomp_dadda_sum   = {(4 + 2*(MWIDTH+GRS_WIDTH)){(mode_i == 2)}} ^ dadda_sum;
        onescomp_dadda_carry = {(4 + 2*(MWIDTH+GRS_WIDTH)){(mode_i == 2)}} ^ dadda_carry;
    end

    always_comb begin : CSA1_INPUT_A
        case (mode_i)
            3       : csa1_a = rem_i;
            default : csa1_a = onescomp_dadda_sum;
        endcase
    end

    always_comb begin : CSA1_INPUT_B
        case (mode_i)
            3       : csa1_b = add_bi;
            default : csa1_b = onescomp_dadda_carry;
        endcase
    end

    always_comb begin : CSA1_INPUT_C
        case (mode_i)
            default : csa1_c = add_ai;
        endcase
    end


    always_comb begin : CARRY
        carry[1] = ((mode_i == 2) || (mode_i == 3 && whichQuo_i[1]));
        carry[0] =  (mode_i == 2) || (mode_i == 3);
    end

    csa #(4 + 2*(MWIDTH+GRS_WIDTH)) csa1 (
        .opa_i(csa1_a),
        .opb_i(csa1_b),
        .opc_i(csa1_c),
        .sum_o(csa1_sum),
        .carry_o(csa1_carry)
    );

    kogge #(4 + 2*(MWIDTH+GRS_WIDTH)) adder (
        .opa_i(csa1_sum),
        .opb_i({csa1_carry, carry[1]}),
        .cin_i(carry[0]),
        .sum_o(out_o)
    );

    always_comb begin : LT_OUTPUT
        lt_o = out_o[0];
    end

    always_comb begin : EQ_OUTPUT
        eq_o = ~|out_o[0: -2*(MWIDTH+GRS_WIDTH)];
    end

endmodule
