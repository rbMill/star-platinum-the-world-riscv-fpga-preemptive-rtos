module mod_dadda58 #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3,
    parameter NUM_MUL = 1
)(
    input   logic                             isInt_i,
    input   logic                             isDouble_i,
    input   logic                             isIntM1_i,       // Indicates 
    input   logic                             int_sign_i,
    input   logic [ 2:                     0] mode_i,
    input   logic [ 1:   -(MWIDTH+GRS_WIDTH)] mul_ai,
    input   logic [ 1:   -(MWIDTH+GRS_WIDTH)] mul_bi,
    input   logic [ 0:   -(MWIDTH+GRS_WIDTH)] num_i,
    input   logic [ 3: -2*(MWIDTH+GRS_WIDTH)] den_sub_i,
    input   logic [ 0:             -(MWIDTH)] quo_i,
    input   logic [ 3: -2*(MWIDTH+GRS_WIDTH)] rem_i,
    output  logic [ 3: -2*(MWIDTH+GRS_WIDTH)] out_o,
    output  logic                             lt_o,
    output  logic                             eq_o
);
    
    /**************************************************************************
                                      MODES

        0 - Multiply
        1 - Rem Calculation (State 2 and State 3 for FP, State 2 only for Int)
        2 - Rem Compare to Den >> 54 or 25 OR Rem Compare to Den >> 55 or 26
        3 - Int Sign Correction (State 3 for Int)
    **************************************************************************/

    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] dadda_sum;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] dadda_carry;

    wallace58 mul (
        .x(mul_ai),
        .y(mul_bi),
        .z0(dadda_sum),
        .z1(dadda_carry)
    );

    // dadda58 mul (
    //     .x(mul_ai),
    //     .y(mul_bi),
    //     .z0(dadda_sum),
    //     .z1(dadda_carry)
    // );
    
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] onescomp_dadda_sum;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] onescomp_dadda_carry;
    always_comb begin : ONES_COMPLEMENTER_DADDA
        onescomp_dadda_sum   = {(4 + 2*(MWIDTH+GRS_WIDTH)){(mode_i == 1)}} ^ dadda_sum;
        onescomp_dadda_carry = {(4 + 2*(MWIDTH+GRS_WIDTH)){(mode_i == 1)}} ^ dadda_carry;
    end

    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_a;
    always_comb begin : CSA1_INPUT_A
        case (mode_i)
            0, 1    : csa1_a = onescomp_dadda_sum;
            2       : csa1_a = rem_i;
            3       : csa1_a = NUM_MUL ? (quo_i ^ {32{int_sign_i}}) : (rem_i ^ {32{int_sign_i}});
            default : csa1_a = rem_i;
        endcase
    end

    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_b;
    always_comb begin : CSA1_INPUT_B
        case (mode_i)
            2       : csa1_b = den_sub_i;
            3       : csa1_b = den_sub_i & {32{isIntM1_i}};
            default : csa1_b = onescomp_dadda_carry;
        endcase
    end

    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_c;
    always_comb begin : CSA1_INPUT_C
        case (mode_i)
            0 : csa1_c = 0;
            1 : csa1_c = isInt_i ? num_i : {3'd0, num_i, 56'd2};                        // 56'd2 is +1 for ~dadda_sum, +1 for ~dadda_carry to get their 2's complement
            3 : csa1_c = NUM_MUL ? (int_sign_i || isIntM1_i) : 
                                   ({(isIntM1_i && int_sign_i) , (!isIntM1_i && int_sign_i)});     // +2 if Real Quo = Quo - 1 since OpA and OpB are both 2s Complemented
                                                                                        // +1 if Real Quo = Quo OR Quo + 1 since only OpA is 2s Complemented
            default: csa1_c = 1;
        endcase
    end

    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_sum;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] csa1_carry;
    csa #(4 + 2*(MWIDTH+GRS_WIDTH)) csa1 (
        .opa_i(csa1_a),
        .opb_i(csa1_b),
        .opc_i(csa1_c),
        .sum_o(csa1_sum),
        .carry_o(csa1_carry)
    );

    kogge #(4 + 2*(MWIDTH+GRS_WIDTH)) adder (
        .opa_i(csa1_sum),
        .opb_i({csa1_carry, isInt_i && (mode_i == 1)}),
        .cin_i(isInt_i && (mode_i == 1)),
        .sum_o(out_o)
    );

    always_comb begin : LT_OUTPUT
        lt_o = out_o[0];
    end

    always_comb begin : EQ_OUTPUT
        eq_o = ~|out_o[0: -2*(MWIDTH+GRS_WIDTH)];
    end

endmodule
