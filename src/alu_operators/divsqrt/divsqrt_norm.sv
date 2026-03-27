module divsqrt_norm #(
    parameter MWIDTH = 53, 
    parameter GRS_WIDTH = 6,
    parameter SWIDTH = $clog2(MWIDTH+GRS_WIDTH)
)(
    input   logic [         2 :            0] ctrl_i,
    input   logic [         3:             0] state_i,
    input   logic                             iter_done_i,
    input   logic [MWIDTH - 1 :            0] opa_i,
    input   logic [MWIDTH - 1 :            0] opb_i,
    input   logic [MWIDTH - 1 :   -GRS_WIDTH] num_i,
    input   logic [MWIDTH - 1 :   -GRS_WIDTH] den_i,
    input   logic [        12 :            0] interm_exp_i,
    input   logic [        12 :            0] new_exp_i,
    input   logic [        12 :            0] IsNewExpNeg_i,
    output  logic [SWIDTH     :            0] num_lzc_o,
    output  logic [SWIDTH     :            0] den_lzc_o,
    output  logic [MWIDTH - 1 :   -GRS_WIDTH] numshift_o,
    output  logic [MWIDTH - 1 :   -GRS_WIDTH] denshift_o
);
    
    /********************************************************************
                        START OF LEADING ZERO COUNTER
    ********************************************************************/
    logic [MWIDTH - 1: -GRS_WIDTH] num_lzc_i;
    leadzero #(MWIDTH+GRS_WIDTH) num_lzc (
        .in(num_lzc_i),
        .out(num_lzc_o)
    );

    always_comb begin   : NUMERATOR_LZC_INPUT
        if (state_i == 4 && ~ctrl_i[2]) begin
            num_lzc_i = num_i;
        end
        else if ( iter_done_i ) begin
            num_lzc_i = num_i;
        end
        else begin
            num_lzc_i = {opa_i, (GRS_WIDTH)'(0)};          
        end
    end

    logic [MWIDTH - 1: -GRS_WIDTH] den_lzc_i;
    leadzero #(MWIDTH+GRS_WIDTH) den_lzc (
        .in(den_lzc_i),
        .out(den_lzc_o)
    );

    always_comb begin   : DENOMINATOR_LZC_INPUT
        // if (state_i == 6) begin
        //     den_lzc_i = den_i;
        // end
        // else begin
            den_lzc_i = {opb_i, (GRS_WIDTH)'(0)};  
        // end        
    end
    /********************************************************************
                         END OF LEADING ZERO COUNTER
    ********************************************************************/


    /********************************************************************
                          START OF BARREL SHIFTING
    ********************************************************************/

    logic [MWIDTH - 1 : -GRS_WIDTH] numshift_i;
    logic [SWIDTH - 1 :          0] numshift_count;
    logic                           numshift_dir;

    always_comb begin   : NUMERATOR_SHIFTER_INPUTS
        // INT OPS: Normalize Quotient to remove the Fractional Part
        if (state_i == 4 && !ctrl_i[2]) begin                                     
            numshift_i      = num_i;                                          
            numshift_count  = interm_exp_i[11:0];    // Shifts the Quotient until only the integer part is left 
            numshift_dir    = 1;
        end

        // Normalize the Mantissa Before Rounding
        else if ( iter_done_i && ctrl_i[2]) begin                                 
            if (IsNewExpNeg_i) begin                                              
                numshift_i      = num_i;              
                numshift_count  = new_exp_i > (MWIDTH + GRS_WIDTH - 1) ? {SWIDTH{1'b1}} : new_exp_i + 1;
                numshift_dir    = 1;                    // If NewExp is negative and its magnitude is GT mantissa width, answer underflows to 0
            end
            else if (~|new_exp_i) begin               // For New Exp == 0
                numshift_i      = num_i;              // If HBit of Mantissa is 1, it is shifted to the right to make it 0 (Exponent still 0)
                numshift_count  = 1;                    // If HBit of Mantissa is 0, there is no need to shift
                numshift_dir    = 1;
            end
            else begin
                if (num_lzc_o[SWIDTH]) begin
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


endmodule