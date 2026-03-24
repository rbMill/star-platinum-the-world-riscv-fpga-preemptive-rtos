`timescale 1ns/100ps

module divsqrt2 #(
    parameter MWIDTH = 53, 
    parameter GRS_WIDTH = 6,
    parameter MAX_ITER   = $clog2(MWIDTH+GRS_WIDTH) + 1
)(
    input  logic                    clk,
    input  logic                    rst_n,
    input  logic                    valid_i,
    input  logic [         2 :  0]  ctrl_i,
    input  logic [MWIDTH - 1 :  0]  opa_i,
    input  logic [MWIDTH - 1 :  0]  opb_i,
    input  logic [        12 :  0]  expa_i,
    input  logic [        12 :  0]  expb_i,
    input  logic                    int_sign_i,
    output logic [MWIDTH - 1 :  0]  quo_o,
    output logic [        31 :  0]  rem_o,
    output logic [        10 :  0]  exp_o,
    output logic [        -1 : -3]  grs_o,
    output logic                    valid_o
);

    localparam SWIDTH   = $clog2(MWIDTH+GRS_WIDTH);
    localparam FSMWIDTH = $clog2(MAX_ITER+3);

    logic [MWIDTH - 1: -GRS_WIDTH]  num_reg;
    logic [MWIDTH - 1: -GRS_WIDTH]  den_reg;


    /********************************************************************
                             START OF STATE LOGIC
    ********************************************************************/   
    logic [FSMWIDTH - 1 : 0] state;
    logic [FSMWIDTH - 1 : 0] next_state;

    always_ff @( posedge clk or negedge rst_n ) begin : STATE
        if (!rst_n) begin
            state <= 0;
        end
        else if (!valid_i) begin
            state <= 0;
        end
        else begin
            state <= next_state;
        end
    end
     
    always_comb begin   : NEXT_STATE
        if ( (({ctrl_i[2], ctrl_i[0]} == 0 && state == 6)  ||
                   ({ctrl_i[2], ctrl_i[0]} == 1 && state == 7)  ||
                   ( ctrl_i[2] && state == 6) )) begin
            next_state = 0;
        end
        else begin
            next_state = state + 1;
        end
    end

    /********************************************************************
                              END OF STATE LOGIC
    ********************************************************************/    


    /********************************************************************
                        START OF LEADING ZERO COUNTER
    ********************************************************************/
    logic [MWIDTH - 1: -GRS_WIDTH] num_lzc_i;
    logic [SWIDTH    :          0] num_lzc_o;
    leadzero #(MWIDTH+GRS_WIDTH) num_lzc (
        .in(num_lzc_i),
        .out(num_lzc_o)
    );

    always_comb begin   : NUMERATOR_LZC_INPUT
        if (state == 4 && ~ctrl_i[2]) begin
            num_lzc_i = num_reg;
        end
        else if (state == 6) begin
            num_lzc_i = num_reg;
        end
        else begin
            num_lzc_i = {opa_i, (GRS_WIDTH)'(0)};          
        end
    end

    logic [MWIDTH - 1: -GRS_WIDTH] den_lzc_i;
    logic [SWIDTH    :          0] den_lzc_o;
    leadzero #(MWIDTH+GRS_WIDTH) den_lzc (
        .in(den_lzc_i),
        .out(den_lzc_o)
    );

    always_comb begin   : DENOMINATOR_LZC_INPUT
        if (state == 6) begin
            den_lzc_i = den_reg;
        end
        else begin
            den_lzc_i = {opb_i, (GRS_WIDTH)'(0)};  
        end        
    end
    /********************************************************************
                         END OF LEADING ZERO COUNTER
    ********************************************************************/


    /********************************************************************
                        START OF EXPONENT CALCULATOR
    ********************************************************************/

    logic [12:0] exp_calc_ai;
    logic [12:0] exp_calc_bi;
    logic        exp_calc_mode;
    logic [12:0] exp_calc_o;
    addsub #(13) exp_calc (
        .opa_i(exp_calc_ai),
        .opb_i(exp_calc_bi),
        .mode_i(exp_calc_mode),
        .out(exp_calc_o)
    );

    logic [12:0] interm_exp_reg;
    always_ff @( posedge clk or negedge rst_n ) begin    : EXP_BUFFER
        if (!rst_n) begin
            interm_exp_reg <= 0;
        end
        else if (!valid_i) begin
            interm_exp_reg <= 0;
        end
        else if (state < 1 &&  ctrl_i[2]) begin
            interm_exp_reg <= exp_calc_o;
        end
        else if (state < 2 && !ctrl_i[2]) begin
            interm_exp_reg <= exp_calc_o;
        end
    end

    // Only used by FP Operations
    logic [12:0] new_exp_reg;
    always_ff @( posedge clk or negedge rst_n ) begin    : NEW_EXP_BUFFER
        if (!rst_n) begin
            new_exp_reg <= 0;
        end
        else if (!valid_i) begin
            new_exp_reg <= 0;
        end
        else if (state >= 1) begin
            new_exp_reg <= exp_calc_o;
        end
    end

    logic IsNewExpNeg;
    always_ff @( posedge clk or negedge rst_n ) begin    : IS_NEWEXP_NEG
        if (!rst_n) begin
            IsNewExpNeg <= 0;
        end
        else if (!valid_i) begin
            IsNewExpNeg <= 0;
        end
        else if (state == 4) begin
            IsNewExpNeg <= new_exp_reg[12];
        end
    end

    always_comb begin   : EXP_ADDSUB_INPUTS
        case (state)
            0: begin
                exp_calc_ai     = den_lzc_o;                    // Initial Normalization to make num and den ...
                exp_calc_bi     = num_lzc_o;                    // ... within the range [0.5, 1)          
                exp_calc_mode   = 1;                            // Stored in interm_exp_reg
            end
            1: begin
                if (ctrl_i[2]) begin                                            // For FP Division
                    exp_calc_ai     = ((~|expa_i) && (|opa_i)) ? 1 : expa_i;    // Gets ExpDiff = ExpA - ExpB
                    exp_calc_bi     = ((~|expb_i) && (|opb_i)) ? 1 : expb_i;    // Stored in new_exp_reg
                    exp_calc_mode   = 1;     
                end
                else begin
                    exp_calc_ai     = MWIDTH+GRS_WIDTH-1;       // Gets the Shift to Get the Quotient of Int Div
                    exp_calc_bi     = interm_exp_reg[12] ? (MWIDTH+GRS_WIDTH-1 - (2**SWIDTH-1)) : interm_exp_reg[11:0];    
                    exp_calc_mode   = 1;                        //Stored in interm_exp_reg
                end
            end
            2: begin
                exp_calc_ai     = new_exp_reg;                  // Gets the Underbiased New Exp = ExpDiff + interm_exp_reg
                exp_calc_bi     = interm_exp_reg;               // Stored in new_exp_reg
                exp_calc_mode   = 0;
            end            
            3: begin
                exp_calc_ai     = new_exp_reg;                  // Gets the Unnormalized New Exp = Underbiased New Exp + Bias
                exp_calc_bi     = &ctrl_i[2:1] ? 1023 : 127;    // Stored in new_exp_reg
                exp_calc_mode   = 0;
            end
            4: begin
                exp_calc_ai     = 0;                            // Gets the Magnitude of the Unnormalized New Exp
                exp_calc_bi     = new_exp_reg;                  // Stored in new_exp_reg
                exp_calc_mode   = new_exp_reg[12];
            end
            6: begin
                if (!IsNewExpNeg && |new_exp_reg && !num_lzc_o[SWIDTH] && (new_exp_reg > num_lzc_o)) begin
                    exp_calc_ai     = new_exp_reg;              // Gets the Normalized Exponent
                    exp_calc_bi     = num_lzc_o;                // Subtracts leading zero if quotient mantissa has no HBit of 1
                    exp_calc_mode   = 1;
                end
                else begin
                    exp_calc_ai     = 0;                        // Normalized Exp = 0 for cases like:
                    exp_calc_bi     = 0;                        //  - Negative New Exp
                    exp_calc_mode   = 0;                        //  - Zero Quotient
                end
            end
            default: begin
                exp_calc_ai     = new_exp_reg;
                exp_calc_bi     = 0;    
                exp_calc_mode   = 0;
            end
        endcase
    end

    /********************************************************************
                         END OF EXPONENT CALCULATOR
    ********************************************************************/

    /********************************************************************
                          START OF BARREL SHIFTING
    ********************************************************************/

    logic [MWIDTH - 1 : -GRS_WIDTH] numshift_i;
    logic [SWIDTH - 1 :          0] numshift_count;
    logic                           numshift_dir;
    logic [MWIDTH - 1 : -GRS_WIDTH] numshift_o;

    always_comb begin   : NUMERATOR_SHIFTER_INPUTS
        // INT OPS: Normalize Quotient to remove the Fractional Part
        if (state == 4 && !ctrl_i[2]) begin                                     
            numshift_i      = num_reg;                                          
            numshift_count  = interm_exp_reg[11:0];    // Shifts the Quotient until only the integer part is left 
            numshift_dir    = 1;
        end

        // Normalize the Mantissa Before Rounding
        else if (state == 6 && ctrl_i[2]) begin                                 
            if (IsNewExpNeg) begin                                              
                numshift_i      = num_reg;              
                numshift_count  = new_exp_reg > (MWIDTH + GRS_WIDTH - 1) ? {SWIDTH{1'b1}} : new_exp_reg + 1;
                numshift_dir    = 1;                    // If NewExp is negative and its magnitude is GT mantissa width, answer underflows to 0
            end
            else if (~|new_exp_reg) begin               // For New Exp == 0
                numshift_i      = num_reg;              // If HBit of Mantissa is 1, it is shifted to the right to make it 0 (Exponent still 0)
                numshift_count  = 1;                    // If HBit of Mantissa is 0, there is no need to shift
                numshift_dir    = 1;
            end
            else begin
                if (num_lzc_o[SWIDTH]) begin
                    numshift_i      = num_reg;
                    numshift_count  = 0;
                    numshift_dir    = 0;
                end
                else if (new_exp_reg[11:0]  > num_lzc_o) begin
                    numshift_i      = num_reg;
                    numshift_count  = num_lzc_o;
                    numshift_dir    = 0;
                end
                else if (new_exp_reg[11:0] == num_lzc_o) begin
                    numshift_i      = num_reg;
                    numshift_count  = num_lzc_o - 1;
                    numshift_dir    = 0;
                end
                else begin
                    numshift_i      = num_reg;
                    numshift_count  = new_exp_reg;
                    numshift_dir    = 0;
                end
            end
        end

        // Normalizes the numerator to make it within [0.5, 1)
        else begin                                  
            numshift_i      = {1'b0, opa_i, (GRS_WIDTH-1)'(0)};
            numshift_count  = num_lzc_o;
            numshift_dir    = 0;
        end
    end

    b_shift #(MWIDTH + GRS_WIDTH) num_shift (
        .in(numshift_i),
        .s(numshift_count),
        .lr(numshift_dir),
        .m(0),
        .out(numshift_o)
    );


    logic [MWIDTH - 1 : -GRS_WIDTH] denshift_i;
    logic [SWIDTH - 1 :          0] denshift_count;
    logic                           denshift_dir;
    logic [MWIDTH - 1 : -GRS_WIDTH] denshift_o;

    always_comb begin   : DENOMINATOR_SHIFTER_INPUTS
        denshift_i      = {1'b0, opb_i, (GRS_WIDTH-1)'(0)};
        denshift_count  = den_lzc_o;
        denshift_dir    = 0;
    end

    b_shift #(MWIDTH + GRS_WIDTH) den_shift (
        .in(denshift_i),
        .s(denshift_count),
        .lr(denshift_dir),
        .m(0),
        .out(denshift_o)
    );

    /********************************************************************
                           END OF BARREL SHIFTING
    ********************************************************************/


    /********************************************************************
                       START OF INITIAL APPROXIMATION
    ********************************************************************/

    logic isDiv;
    always_comb begin   : IS_DIV
        isDiv = ~(ctrl_i[2] && ctrl_i[0]);
    end

    logic [11:0] approx;
    divsqrt_lut lut (   .index_i(denshift_o[MWIDTH-3 -: 8]),
                        .isDiv_i(isDiv),
                        .approx_o(approx));

    logic [11:0] lut_approx;
    always_ff @( posedge clk or negedge rst_n ) begin    : LUT_APPROX_REG
        if (!rst_n) begin
            lut_approx <= 0;
        end
        else if (!valid_i) begin
            lut_approx <= 0;
        end
        else begin
            lut_approx <= approx;
        end
    end

    /********************************************************************
                        END OF INITIAL APPROXIMATION
    ********************************************************************/


    /********************************************************************
                       START OF GOLDSCHMIDT ITERATOR
    ********************************************************************/

    logic [MWIDTH : -GRS_WIDTH] coeff;
    logic [MWIDTH : -GRS_WIDTH] coeff_calc_ai;
    logic [MWIDTH : -GRS_WIDTH] coeff_calc_bi;
    addsub #(1 + MWIDTH + GRS_WIDTH) coeff_calc (
        .opa_i(coeff_calc_ai),
        .opb_i(coeff_calc_bi),
        .mode_i(1),
        .out(coeff)
    );

    always_comb begin   : COEFFICIENT_ADDSUB
        if (state == 1) begin                                                           // Use Initial Approximation to get No and Do
            coeff_calc_ai = {lut_approx, (MWIDTH+GRS_WIDTH+1-12)'(0)};
            coeff_calc_bi = 0;
        end
        else if (state == 5 && ctrl_i == 0 &&  int_sign_i) begin
            coeff_calc_ai = 0;
            coeff_calc_bi = num_reg;
        end
        else if (state == 5 && ctrl_i == 0 && !int_sign_i) begin
            coeff_calc_ai = num_reg;
            coeff_calc_bi = 0;
        end
        else if (state == 5 && ~ctrl_i[2]) begin
            coeff_calc_ai = num_reg;
            coeff_calc_bi = 0;
        end
        else if (state == 6 && ((ctrl_i == 1 && !int_sign_i) || (ctrl_i == 3))) begin
            coeff_calc_ai = opa_i;
            coeff_calc_bi = num_reg;
        end
        else if (state == 6 && (ctrl_i == 1) &&  int_sign_i) begin
            coeff_calc_ai = num_reg;
            coeff_calc_bi = opa_i;
        end
        else begin                                                    // 
            coeff_calc_ai = {1'b1, (MWIDTH+GRS_WIDTH)'(0)};
            coeff_calc_bi = den_reg;
        end
        // else if ( state <= 5 ) begin                                                    // 
        //     coeff_calc_ai = {1'b1, (MWIDTH+GRS_WIDTH)'(0)};
        //     coeff_calc_bi = den_reg;
        // end
        // else begin
        //     coeff_calc_ai = num_reg;
        //     coeff_calc_bi = 0;            
        // end
    end

    logic [MWIDTH     :   -GRS_WIDTH] num_fact_b;
    logic [2*MWIDTH-1 : -2*GRS_WIDTH] num_prod;
    always_comb begin   : OPB_NUMERATOR_MULTIPLIER
        if (state == 5 && (ctrl_i == 1 || ctrl_i == 3)) begin
            num_fact_b = opb_i;
        end
        else begin
            num_fact_b = num_reg;
        end
    end

    // NUMERATOR MULTIPLIER
    dadda78 num_mul (.opa_i(coeff), .opb_i(num_fact_b), .prod_o(num_prod));

    // DENOMINATOR MULTIPLIER
    logic [2*MWIDTH-1 : -2*GRS_WIDTH] den_prod;
    dadda78 den_mul (.opa_i(coeff), .opb_i(den_reg), .prod_o(den_prod));

    /********************************************************************
                        END OF GOLDSCHMIDT ITERATOR
    ********************************************************************/


    always_ff @( posedge clk or negedge rst_n ) begin    : NUMERATOR_REGISTER
        if (!rst_n) begin
            num_reg <= 0;
        end
        else if (!valid_i) begin
            num_reg <= 0;
        end
        else if ( ctrl_i[2] && (state == 0)) begin
            num_reg <= numshift_o;
        end
        else if (!ctrl_i[2] && (state == 0 || state == 4)) begin
            num_reg <= numshift_o;
        end
        else if (opa_i == opb_i) begin
            num_reg <= {2'd1, (MWIDTH+GRS_WIDTH-1)'(0)};
        end
        // else if (state == 5 && ~ctrl_i[2]) begin
        //     num_reg <= num_prod;
        // end
        else if (state == 5 && (ctrl_i == 1 || ctrl_i == 3)) begin
            num_reg <= num_prod;
        end
        // else if (state > 0) begin
        //     num_reg <=  num_prod[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH] + (num_prod[2*MWIDTH-2-(MWIDTH+GRS_WIDTH)] && ~ctrl_i[2]);
        // end
        else if (state > 0 &&  ctrl_i[2]) begin
            num_reg <=  num_prod[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH];
        end
        else if (state > 0 && ~ctrl_i[2]) begin
            num_reg <=  {num_prod[2*MWIDTH-2 -: 32], (MWIDTH+GRS_WIDTH-32)'(0)} + {num_prod[2*MWIDTH-2-32], (MWIDTH+GRS_WIDTH-32)'(0)};
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin    : DENOMINATOR_REGISTER
        if (!rst_n) begin
            den_reg <= 0;
        end
        else if (!valid_i) begin
            den_reg <= 0;
        end
        else if (opa_i == opb_i) begin
            den_reg <= {2'd1, (MWIDTH+GRS_WIDTH-1)'(0)};
        end
        else if (state == 3 && ~ctrl_i[2]) begin
            den_reg <= {2'd1, (MWIDTH+GRS_WIDTH-1)'(0)};
        end
        // else if (state == 5) begin
        //     den_reg <= num_reg;
        // end
        else if (state == 0) begin
            den_reg <= denshift_o;
        end
        // else if (state == MAX_ITER) begin
        //     den_reg <= num_reg;
        // end
        // else if (state > 0) begin
        //     den_reg <=  den_prod[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH] + (den_prod[2*MWIDTH-2-(MWIDTH+GRS_WIDTH)] && ~ctrl_i[2]);
        // end
        else if (state > 0 && ctrl_i[2]) begin
            den_reg <=  den_prod[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH];
        end
        else if (state > 0 && ~ctrl_i[2]) begin
            den_reg <=  {den_prod[2*MWIDTH-2 -: 32], (MWIDTH+GRS_WIDTH-32)'(0)} + {den_prod[2*MWIDTH-2-32], (MWIDTH+GRS_WIDTH-32)'(0)};
        end
    end

    /********************************************************************
                          START OF STICKY BIT LOGIC
    ********************************************************************/ 

    logic sticky;
    always_ff @( posedge clk or negedge rst_n ) begin    : STICKY_BIT
        if (!rst_n) begin
            sticky <= 0;
        end
        else if (!valid_i) begin
            sticky <= 0;
        end
        else if (state < 6 && isDiv &&  &ctrl_i[2:1]) begin
            sticky <= sticky || |num_prod[2*MWIDTH-2-(MWIDTH+GRS_WIDTH) : -2*GRS_WIDTH];
        end
    end

    /********************************************************************
                           END OF STICKY BIT LOGIC
    ********************************************************************/ 



    /********************************************************************
                            START OF OUTPUT LOGIC
    ********************************************************************/
    always_comb begin   : OUTPUT_EXPONENT
        if (((exp_calc_o >= 2047) && ctrl_i == 6) ||
            ((exp_calc_o >=  255) && ctrl_i == 4)) begin
            exp_o = {11{1'b1}};
        end
        else begin
            exp_o = exp_calc_o;
        end
    end
    
    always_comb begin   : OUTPUT_QUOTIENT_MANTISSA
        if (((exp_calc_o >= 2047) && ctrl_i == 6) ||
            ((exp_calc_o >=  255) && ctrl_i == 4)) begin
            quo_o = 0;        
        end
        else if (ctrl_i[2] && opa_i == opb_i) begin
            quo_o = {1'b1, (MWIDTH-1)'(0)};
        end
        else if (ctrl_i == 4) begin
            quo_o = {numshift_o[52 -: 24], 29'd0};
        end
        else if (ctrl_i == 6) begin
            quo_o = numshift_o[52  :  0];
        end
        else if (interm_exp_reg[12]) begin
            quo_o = 0;
        end
        else begin
            quo_o = coeff;
        end
    end

    always_comb begin   : OUTPUT_REMAINDER
        if (opb_i == 1 || opa_i == 0 || (opa_i == opb_i)) begin
            rem_o = 0;
        end
        else begin
            rem_o = coeff;
        end
    end

    always_comb begin   : OUTPUT_GRS
        if (opa_i == opb_i) begin
            grs_o        = 0;
        end 
        else if (&ctrl_i[2:1]) begin
            grs_o[-1:-2] =  numshift_o[-1 :         -2];
            grs_o[   -3] = |numshift_o[-3 : -GRS_WIDTH] || (IsNewExpNeg && |opa_i) || sticky;
        end
        else begin
            grs_o[-1:-2] =  numshift_o[28 : 27];
            grs_o[   -3] = |numshift_o[26 : 10] || (IsNewExpNeg && |opa_i);
        end
    end

    always_comb begin   : OUTPUT_VALID
        if ({ctrl_i[2], ctrl_i[0]} == 0) begin
            valid_o = state == 5;
        end
        else if ({ctrl_i[2], ctrl_i[0]} == 1) begin
            valid_o = state == 6;
        end
        else if (ctrl_i[2]) begin
            valid_o = state == 6;
        end
        else begin
            valid_o = 0;
        end
    end

    /********************************************************************
                             END OF OUTPUT LOGIC
    ********************************************************************/

endmodule
