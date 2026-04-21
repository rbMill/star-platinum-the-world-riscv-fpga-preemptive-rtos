module divsqrt_norm #(
    parameter MWIDTH = 53, 
    parameter GRS_WIDTH = 3,
    parameter SWIDTH = $clog2(MWIDTH+GRS_WIDTH)
)(
    input   logic [     2 :                   0] ctrl_i,
    input   logic [     3:                    0] state_i,
    input   logic                                isInt_i,
    input   logic                                isDiv_i,
    input   logic                                isDouble_i,
    input   logic                                even_biased_exp_i,
    input   logic                                iter_done_i,
    input   logic [    -1 :                 -53] opa_i,
    input   logic [    -1 :                 -53] opb_i,
    input   logic [     0 : -(MWIDTH+GRS_WIDTH)] num_i,
    input   logic [    12 :                   0] interm_exp_i,
    input   logic [    12 :                   0] new_exp_i,
    input   logic                                IsNewExpNeg_i,
    output  logic [SWIDTH :                   0] num_lzc_o,
    output  logic [SWIDTH :                   0] den_lzc_o,
    output  logic [     0 : -(MWIDTH+GRS_WIDTH)] numshift_o,
    output  logic [     0 : -(MWIDTH+GRS_WIDTH)] denshift_o,
    output  logic [    -1 :                  -3] grs_o,
    output  logic                                denorm_done_o       // FOR INTEGER
);

    // LEADING ZERO COUNTER SIGNALS
    logic [ 0: -(MWIDTH+GRS_WIDTH) ] num_lzc_i;
    logic [ 0: -(MWIDTH+GRS_WIDTH) ] den_lzc_i;

    // NUMERATOR SHIFTER SIGNALS
    logic [         0 : -(MWIDTH+GRS_WIDTH) ] numshift_i;
    logic [SWIDTH - 1 :                   0 ] numshift_count;
    logic                                     numshift_dir;

    // DENOMINATOR SHIFTER SIGNALS
    logic  [         0 : -(MWIDTH+GRS_WIDTH) ]  denshift_i;
    logic  [SWIDTH - 1 :                   0 ]  denshift_count;
    logic                                       denshift_dir;

    always_comb begin : INT_DENORMALIZE_DONE
        denorm_done_o = iter_done_i && isInt_i;
    end

    /********************************************************************
                        START OF LEADING ZERO COUNTER
    ********************************************************************/
    leadzero #(1+MWIDTH+GRS_WIDTH) num_lzc (
        .in(num_lzc_i),
        .out(num_lzc_o)
    );

    always_comb begin   : NUMERATOR_LZC_INPUT
        if ( iter_done_i ) begin
            num_lzc_i = num_i;
        end
        else begin
            num_lzc_i = {opa_i, (GRS_WIDTH+1)'(0)};          // X.XXXXXXX...0000
        end
    end

    leadzero #(1+MWIDTH+GRS_WIDTH) den_lzc (
        .in(den_lzc_i),
        .out(den_lzc_o)
    );

    always_comb begin   : DENOMINATOR_LZC_INPUT
        den_lzc_i = {opb_i, (GRS_WIDTH+1)'(0)};          
    end
    /********************************************************************
                         END OF LEADING ZERO COUNTER
    ********************************************************************/


    /********************************************************************
                          START OF BARREL SHIFTING
    ********************************************************************/

    always_comb begin   : NUMERATOR_SHIFTER_INPUTS
        // INT OPS: Denormalize Quotient to remove the Fractional Part
        if ( iter_done_i && isInt_i ) begin                                     
            numshift_i      = num_i;                                          
            numshift_count  = interm_exp_i[11:0];           // Shifts the Quotient until only the integer part is left 
            numshift_dir    = 1;
        end

        // Normalize the Mantissa Before Rounding
        else if ( iter_done_i && !isInt_i) begin                                 
            if (IsNewExpNeg_i && (ctrl_i == 6 || ctrl_i == 7)) begin                                              
                numshift_i      = num_i;              
                numshift_count  = new_exp_i >= (MWIDTH + GRS_WIDTH + 1) ? (MWIDTH + GRS_WIDTH + 1) : new_exp_i + 1;
                numshift_dir    = 1;                    // If NewExp is negative and its magnitude is GT mantissa width, answer underflows to 0
            end
            else if (IsNewExpNeg_i && (ctrl_i == 4 || ctrl_i == 5)) begin                                              
                numshift_i      = num_i;              
                numshift_count  = new_exp_i >= (24 + GRS_WIDTH + 1) ? (24 + GRS_WIDTH + 1) : new_exp_i + 1;
                numshift_dir    = 1;                    // If NewExp is negative and its magnitude is GT mantissa width, answer underflows to 0
            end
            else if (~|new_exp_i) begin               // For New Exp == 0
                numshift_i      = num_i;              // Always right shift by 1
                numshift_count  = 1;                  
                numshift_dir    = 1;
            end
            else begin
                if (num_lzc_o[SWIDTH]) begin                    // Zero Mantissa
                    numshift_i      = num_i;
                    numshift_count  = 0;
                    numshift_dir    = 0;
                end
                else if (new_exp_i[11:0]  > num_lzc_o) begin
                    numshift_i      = num_i;
                    numshift_count  = num_lzc_o;
                    numshift_dir    = 0;
                end
                else if (new_exp_i[11:0] == num_lzc_o) begin
                    numshift_i      = num_i;
                    numshift_count  = num_lzc_o - 1;
                    numshift_dir    = 0;
                end
                else begin
                    numshift_i      = num_i;
                    numshift_count  = new_exp_i;
                    numshift_dir    = 0;
                end
            end
        end

        else if ( !isDiv_i ) begin
            numshift_i      = {opa_i, (GRS_WIDTH+1)'(0)};
            numshift_count  = denshift_count;
            numshift_dir    = denshift_dir;
        end

        // Normalizes the numerator to make it within [0.5, 1)
        else begin                                  
            numshift_i      = {1'b0, opa_i, (GRS_WIDTH)'(0)};
            numshift_count  = num_lzc_o;
            numshift_dir    = 0;
        end
    end

    b_shift #(1 + MWIDTH + GRS_WIDTH) num_shift (
        .in(numshift_i),
        .s(numshift_count),
        .lr(numshift_dir),
        .m(0),
        .out(numshift_o)
    );

    always_comb begin   : DENOMINATOR_SHIFTER_INPUTS
        // INT OPS: Denormalize Quotient to remove the Fractional Part
        if ( iter_done_i && isInt_i ) begin                                     
            denshift_i      = num_i;                                          
            denshift_count  = interm_exp_i[11:0];           // Shifts the Quotient until only the integer part is left 
            denshift_dir    = 1;
        end
        else if ( iter_done_i && !isInt_i ) begin                                     
            if (IsNewExpNeg_i && (ctrl_i == 6 || ctrl_i == 7)) begin                                              
                denshift_i      = num_i;              
                denshift_count  = new_exp_i >= (MWIDTH + GRS_WIDTH + 1) ? 0 : (MWIDTH + GRS_WIDTH + 1) - (new_exp_i + 1);
                denshift_dir    = 0;                    // If NewExp is negative and its magnitude is GT mantissa width, answer underflows to 0
            end
            else if (~|new_exp_i) begin               // For New Exp == 0
                denshift_i      = num_i;              // Always right shift by 1
                denshift_count  = (MWIDTH + GRS_WIDTH + 1) - 1;                  
                denshift_dir    = 0;
            end
            else begin
                if (num_lzc_o[SWIDTH]) begin                    // Zero Mantissa
                    denshift_i      = num_i;
                    denshift_count  = 0;
                    denshift_dir    = 1;
                end
                else if (new_exp_i[11:0]  > num_lzc_o) begin
                    denshift_i      = num_i;
                    denshift_count  = (MWIDTH + GRS_WIDTH + 1) - num_lzc_o;
                    denshift_dir    = 1;
                end
                else if (new_exp_i[11:0] == num_lzc_o) begin
                    denshift_i      = num_i;
                    denshift_count  = (MWIDTH + GRS_WIDTH + 1) - (num_lzc_o - 1);
                    denshift_dir    = 1;
                end
                else begin
                    denshift_i      = num_i;
                    denshift_count  = (MWIDTH + GRS_WIDTH + 1) - new_exp_i;
                    denshift_dir    = 1;
                end
            end
        end
        else if ( !isDiv_i && opa_i[-1] ) begin                                     
            denshift_i      = {opb_i, (GRS_WIDTH+1)'(0)};           // Format X.XXXXXXXXX...0000                    
            denshift_count  = even_biased_exp_i;                    // If Normal FP, only right shift if the Biased Exponent is Even ...
            denshift_dir    = 1;                                    // Since its Unbiased (True Exponent) is Odd                    
        end
        else if ( !isDiv_i && !opa_i[-1] ) begin
            denshift_i      = {opb_i, (GRS_WIDTH+1)'(0)};           // If Subnormal FP, only left shift by an even amount of shift ...
            denshift_count  = {den_lzc_o[SWIDTH-1:1], 1'b0};        // So that the intermediate Unbiased Exponent will be Even as well
            denshift_dir    = 0;
        end
        else begin
            denshift_i      = {1'b0, opb_i, (GRS_WIDTH)'(0)};
            denshift_count  = den_lzc_o;
            denshift_dir    = 0;
        end
    end

    b_shift #(1+MWIDTH+GRS_WIDTH) den_shift (
        .in(denshift_i),
        .s(denshift_count),
        .lr(denshift_dir),
        .m(0),
        .out(denshift_o)
    );

    always_comb begin : GRS_OUTPUT
        if (isDouble_i) begin
            grs_o[-1:-2] =  numshift_o[-53:-54];
            grs_o[-3]    = |denshift_o | |numshift_o[-55:-56];
            // grs_o[-3]    = |denshift_o || num_i[-56];
        end
        else begin            
            grs_o[-1:-2] =  numshift_o[-24:-25];
            grs_o[-3]    = |numshift_o[-26:-48];
        end
    end

    /********************************************************************
                           END OF BARREL SHIFTING
    ********************************************************************/


endmodule