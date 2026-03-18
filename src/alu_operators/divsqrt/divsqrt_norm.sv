module divsqrt_norm (
    input   logic           clk,
    input   logic           rst_n,
    input   logic [ 0: -53] opa_i,
    input   logic [ 0: -53] opb_i,
    input   logic [-2: -3 ] rs_i,
    input   logic           isInt_i,
    input   logic           isDouble_i,
    input   logic [ 2:  0 ] expOp_i,
    output  logic [ 0: -53] norma_o,
    output  logic [ 0: -53] normb_o,
    output  logic [-1: -3 ] grs_o,
    output  logic           isEqualDiv_o
);
    
    /*********************************************************************************

                                EXPONENT OPERATION
    
        0   - Idle
        1   - Get Inter_Exp (Intermediate Exponent) due to First Normalization
        2   - Get ExpDiff = ExpA(opa_i) - ExpB(opb_i)
        3   - Get BiasedExpDiff = ExpDiff + Bias (Single)
        4   - Get BiasedExpDiff = ExpDiff + Bias (Double)
        5   - Get UnnormExp = BiasedExpDiff + Inter_Exp
        6   - Get NormExp   = UnnormExp + ExpDueToFinalNorm
        7   - Integer Normalization ( 54 - Inter_Exp )

    *********************************************************************************/

    /*********************************************************************************

        FP DIV
        State 0 with valid_i- Get the Inter_Exp (Intermediate Exponent) due to Initial Normalization
        State 1             - Get the ExpDiff = ExpA (from opa_i) - ExpB (opb_i)
        State 2             - Get the BiasedExpDiff = ExpDiff + Bias
        State 3             - Get the UnnormExp = Inter_Exp + BiasedExpDiff
        Normalization State - Get the NormExp   = UnnormExp +/- ExpDueToFinalNorm

        During Final Normalization, opa_i will contain the unnormalized mantissa
                                    norma_o will contain the normalized mantissa
                                    opb_i will contain the ExpA - ExpB + Bias
                                    normb_o will contain the normalized exponent
        Else,                       opa_i will contain the unnormalized dividend
        Else,                       norma_i will contain the normalized dividend
                                    opb_i will contain the unnormalized divisor
        Else,                       normb_i will contain the normalized divisor
                                    and their intermediate exponent will be stored
                                    inside the inter_exp;
    
    *********************************************************************************/

    // Variables needed on the top of its line of use
    logic [12:0] inter_exp;
    logic [12:0] exp_diff;
    logic        inter_expsign;
    logic [ 5:0] numshift_count;
    logic [ 5:0] denshift_count;

    /*******************************************************************************
                            START OF LEADING ZERO COUNTER
    *******************************************************************************/

    logic [6:0] numlzc_zeros;
    leadzero #(53) numlzc ( .in(opa_i[-1:-53]),          // Fractional Part only
                            .out(numlzc_zeros));

    logic [6:0] denlzc_zeros;
    leadzero #(53) denlzc ( .in(opb_i[-1:-53]),          // Fractional Part only
                            .out(denlzc_zeros));

    /*******************************************************************************
                             END OF LEADING ZERO COUNTER
    *******************************************************************************/    

    /*******************************************************************************
                        START OF INTERMEDIATE EXPONENT CALCULATION
    *******************************************************************************/

    logic [12:0] expcalc_a;
    logic [12:0] expcalc_b;
    logic        expcalc_mode;

    always_comb begin   : EXPCALC_INPUTS
        case (expOp_i)
            1: begin
                case ({opa_i[0], opb_i[0]})
                    2'b00: begin
                        expcalc_a    = denlzc_zeros;
                        expcalc_b    = numlzc_zeros;
                        expcalc_mode = 1;
                    end
                    2'b11: begin
                        expcalc_a    = 1;
                        expcalc_b    = 1;
                        expcalc_mode = 1;
                    end
                    2'b01: begin
                        expcalc_a    = numlzc_zeros;
                        expcalc_b    = 1;
                        expcalc_mode = 0;
                    end
                    2'b10: begin
                        expcalc_a    = 1;
                        expcalc_b    = denlzc_zeros;
                        expcalc_mode = 0;
                    end
                endcase
                // if (opa_i[0] ^ opb_i[0]) begin
                //     expcalc_a    = numshift_count;
                //     expcalc_b    = denshift_count;
                //     expcalc_mode = 0;
                // end
                // else begin
                //     expcalc_a    = denshift_count;
                //     expcalc_b    = numshift_count;
                //     expcalc_mode = 1;
                // end
            end
            2: begin
                expcalc_a    = opa_i;
                expcalc_b    = opb_i;
                expcalc_mode = 1;
            end
            3: begin
                expcalc_a    = exp_diff;
                expcalc_b    = 127;
                expcalc_mode = 0;
            end
            4: begin
                expcalc_a    = exp_diff;
                expcalc_b    = 1023;
                expcalc_mode = 0;
            end
            5: begin
                expcalc_a    = exp_diff;
                expcalc_b    = inter_exp;
                expcalc_mode = inter_expsign;
            end
            6: begin
                expcalc_a    = 0;               // Might become 1 on certain cases
                expcalc_b    = exp_diff;
                expcalc_mode = exp_diff[12];
            end
            7: begin
                expcalc_a    = 54;
                expcalc_b    = inter_exp;
                expcalc_mode = 1;
            end
            default: begin
                expcalc_a    = 0;
                expcalc_b    = 0;
                expcalc_mode = 0;
            end
        endcase
    end

    logic [12:0] expcalc_o;
    addsub #(13) expcalc (.mode_i(expcalc_mode),
                          .opa_i(expcalc_a),
                          .opb_i(expcalc_b),
                          .out(expcalc_o));


    always_ff @( posedge clk or negedge rst_n) begin : INTERMEDIATE_EXP_REG
        if (~rst_n) begin
            inter_exp     <= 0;
            inter_expsign <= 0;
        end
        else if (expOp_i == 1) begin
            inter_exp     <= expcalc_o;
            inter_expsign <= isInt_i && (~opa_i[0] && opb_i[0]);
        end
        // else if (expOp_i  > 1) begin
        //     inter_exp     <= expcalc_o;
        //     inter_expsign <= expcalc_o[12];
        // end
    end

    always_ff @( posedge clk or negedge rst_n ) begin : EXP_DIFF_REG
        if (~rst_n) begin
            exp_diff <= 0;
        end
        else if (expOp_i > 1 && expOp_i < 6) begin
            exp_diff <= expcalc_o;
        end
    end

    /*******************************************************************************
                         END OF INTERMEDIATE EXPONENT CALCULATION
    *******************************************************************************/
    

    /*******************************************************************************
                            START OF NUMERATOR NORMALIZATION
    *******************************************************************************/

    logic numshift_lr;
    always_comb begin   : NUMSHIFT_DIRECTION
        if (expOp_i == 7) begin
            numshift_lr = 1;                        // Always shift right since it will fill the lower 32 bits      
        end
        else if (expOp_i == 6) begin
            numshift_lr = exp_diff[12];
        end
        else begin
            numshift_lr = opa_i[0];
        end
    end

    always_comb begin   : NUMSHIFT_COUNT
        if (expOp_i == 7 && (inter_expsign || inter_exp[12])) begin
            numshift_count = {6{1'b1}};
        end
        else if (expOp_i == 7 && ~inter_expsign) begin
            numshift_count = expcalc_o;                     
        end
        else if (expOp_i == 6) begin
            if (((exp_diff == 0) || (exp_diff == 1) && ~opa_i[0]) ||
                ((exp_diff  > 0) &&  opa_i[0])) begin
                numshift_count = 0;
            end
            else if ((exp_diff > 1) && ~opa_i[0]) begin
                numshift_count = 1;
            end
            else if (&exp_diff &&  opa_i[0]) begin
                numshift_count = 1;
            end
            else if (&exp_diff && ~opa_i[0]) begin
                numshift_count = 1;
            end
            else if (exp_diff[12] && ~&exp_diff[11:0] && ~opa_i[0]) begin
                numshift_count = expcalc_o;
            end
            else begin
                numshift_count = expcalc_o;
            end
         end
        else if (expOp_i == 0) begin
            numshift_count = 0;
        end
        else if (opa_i[0]) begin
            numshift_count = 1;
        end
        else begin
            numshift_count = numlzc_zeros[5:0];
        end
    end

    logic [0:-54] numshift_i;
    always_comb begin   : NUMSHIFT_INPUT
        if (expOp_i == 1) begin
            numshift_i = opa_i;
        end
        else if (expOp_i == 0) begin
            numshift_i = opa_i;
        end
        else begin
            numshift_i = {opa_i, rs_i[-2]};
        end
    end

    logic [0:-54] numshift_o;
    b_shift #(55) numshift (.in(numshift_i),
                            .s(numshift_count),
                            .lr(numshift_lr),
                            .m(0),
                            .out(numshift_o));

    /*******************************************************************************
                             END OF NUMERATOR NORMALIZATION
    *******************************************************************************/


    /*******************************************************************************
                            START OF DENOMINATOR NORMALIZATION
    *******************************************************************************/
    logic denshift_lr;
    always_comb begin   : DENSHIFT_DIRECTION
        if (expOp_i == 6) begin
            denshift_lr = ~numshift_lr;            
        end
        else begin
            denshift_lr = opb_i[0];
        end
    end

    always_comb begin   : DENSHIFT_COUNT
        if (expOp_i == 6) begin
            denshift_count = 55 - numshift_count;         
        end
        else if (expOp_i == 7) begin
            denshift_count = 0;
        end
        else if (opb_i[0]) begin
            denshift_count = 1;
        end
        else begin
            denshift_count = denlzc_zeros[5:0];
        end
    end

    logic [0:-54] denshift_i;
    always_comb begin   : DENSHIFT_INPUT
        if (expOp_i == 1) begin
            denshift_i = opb_i;
        end
        else if (expOp_i == 7) begin
            denshift_i = opb_i;
        end
        else begin
            denshift_i = {opa_i, rs_i[-2]};
        end
    end

    logic [0:-54] denshift_o;
    b_shift #(55) denshift (.in(denshift_i),
                            .s(denshift_count),
                            .lr(denshift_lr),
                            .m(0),
                            .out(denshift_o));

    /*******************************************************************************
                             END OF DENOMINATOR NORMALIZATION
    *******************************************************************************/

    /*******************************************************************************
                                 START OF OUTPUT LOGIC
    *******************************************************************************/

    always_comb begin   : NORMA_OUTPUT
        norma_o = numshift_o;       // This norma_o when fed to the rounder must
    end                             // only be norma_o[0:-52]

    always_comb begin   : NORMB_OUTPUT
        if (~isInt_i && (expOp_i > 5)) begin
            normb_o = expcalc_o;
        end
        else begin
            normb_o = denshift_o;
        end
    end

    always_comb begin   : GRS_OUTPUT
        if (isDouble_i) begin
            grs_o   = {numshift_o[-53:-54], |denshift_o};
        end
        else begin
            grs_o   = {numshift_o[-24:-25], |denshift_o};
        end
    end

    always_comb begin
        isEqualDiv_o = (expOp_i == 1) && (denshift_o == numshift_o);
    end

    /*******************************************************************************
                                  END OF OUTPUT LOGIC
    *******************************************************************************/


endmodule