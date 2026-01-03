`include "src/alu_operators/b_shift.sv"
`include "src/alu_operators/addsub.sv"
`include "src/alu_operators/magcomp.sv"

    /*
    
        Input: DOUBLE
        manta_i = mant_doubleA
        mantb_i = mant_doubleB
        expa_i  = exp_doubleA
        expb_i  = exp_doubleB

        Input: SINGLE
        manta_i = {mant_singleA, 29'd0}
        mantb_i = {mant_singleB, 29'd0}
        expa_i  = {3'd0, exp_singleA}
        expb_i  = {3'd0, exp_singleB}

    */

module aligner #(
    parameter   FACTOR      = 1,
    localparam  MWIDTH      = 52*FACTOR,                    // Double Precision Mantissa Width                         
    localparam  SM_WIDTH    = 23*FACTOR,                    // Single Precision Mantissa Width                 
    localparam  EWIDTH      = 11,                           // Double Precision Exponent Width
    localparam  GRSWIDTH    = 3,                            // Guard, Round, Sticky Bit
    localparam  EFF_WIDTH   = MWIDTH + GRSWIDTH,            // Mantissa, GRS Bits
    localparam  SWIDTH      = $clog2(EFF_WIDTH),            // Shift Width of the Effective Width
    localparam  FULL_WIDTH  = 1 + MWIDTH + GRSWIDTH         // Hidden, Mantissa, GRS
) (
    input   logic               isDouble,
    input   logic [ MWIDTH-1:0] manta_i,
    input   logic [ MWIDTH-1:0] mantb_i,
    input   logic [       10:0] expa_i, 
    input   logic [       10:0] expb_i, 
    output  logic [EFF_WIDTH:0] manta_o,                     // Hidden, Mantissa, GRS
    output  logic [EFF_WIDTH:0] mantb_o,                     // Hidden, Mantissa, GRS
    output  logic [       10:0] exp_o
);

    // PREPROCESSING
    logic [EFF_WIDTH:0] prep_manta;
    logic [EFF_WIDTH:0] prep_mantb;
    generate
        if (FACTOR == 1) begin
            always_comb begin
                logic hbita = |expa_i;
                logic hbitb = |expb_i;
                prep_manta  = isDouble ? {hbita, manta_i, 3'd0} : {hbita, manta_i[MWIDTH-1 -: 23], 3'd0, 29'd0};
                prep_mantb  = isDouble ? {hbitb, mantb_i, 3'd0} : {hbitb, mantb_i[MWIDTH-1 -: 23], 3'd0, 29'd0};
            end            
        end
    endgenerate

    // COMPARES THE EXPONENT
    logic altb;
    magcomp #(EWIDTH) exp_comp (.op_a(expa_i),
                                .op_b(expb_i),
                                .lt(altb));

    // GETS THE EXPONENT DIFFERENCE
    logic [10:0] exp_high;
    logic [10:0] exp_low;
    logic [10:0] exp_diff;
    always_comb begin
        exp_low  =   altb ? expa_i : expb_i;
        exp_high =  !altb ? expa_i : expb_i; 
    end

    addsub #(EWIDTH) exp_subtractor (   .op_a(exp_high),
                                        .op_b(exp_low),
                                        .mode(1),
                                        .out(exp_diff));

    // ALIGNS THE MANTISSA OF THE LOWER EXPONENT TO THE HIGHER EXPONENT
    logic [EFF_WIDTH:0] mant2shift_i;
    logic [EFF_WIDTH:0] mant2shift_o;
    always_comb begin
        mant2shift_i = altb ? prep_manta : prep_mantb;
    end

    b_shift #(EFF_WIDTH+1) mant_shifter (.in(mant2shift_i),
                                        .lr(1),
                                        .m(0),
                                        .s(exp_diff),
                                        .out(mant2shift_o));


    // Without these Buffers, Implementation Error Occurs due to Multiple Driver on the Output Mantissas
    logic [EFF_WIDTH:0] d_manta_buf;
    logic [EFF_WIDTH:0] d_mantb_buf;
    logic [EFF_WIDTH:0] s_manta_buf;
    logic [EFF_WIDTH:0] s_mantb_buf;

    // Mantissa with Guard and Round Bit
    always_comb begin
        if (isDouble) begin
            if (exp_diff >= 55) begin
                d_manta_buf[EFF_WIDTH: 1] =  altb ? 0 : prep_manta[EFF_WIDTH: 1];
                d_mantb_buf[EFF_WIDTH: 1] = !altb ? 0 : prep_mantb[EFF_WIDTH: 1];
            end
            else begin
                d_manta_buf[EFF_WIDTH: 1] =  altb ? mant2shift_o[EFF_WIDTH: 1] : prep_manta[EFF_WIDTH: 1];
                d_mantb_buf[EFF_WIDTH: 1] = !altb ? mant2shift_o[EFF_WIDTH: 1] : prep_mantb[EFF_WIDTH: 1];
            end
        end
        else begin
            if (exp_diff >= 26) begin
                s_manta_buf[EFF_WIDTH -: 26] =  altb ? 0 : prep_manta[EFF_WIDTH -: 26];
                s_mantb_buf[EFF_WIDTH -: 26] = !altb ? 0 : prep_mantb[EFF_WIDTH -: 26];
            end
            else begin
                s_manta_buf[EFF_WIDTH -: 26] =  altb ? mant2shift_o[EFF_WIDTH -: 26] : prep_manta[EFF_WIDTH -: 26];
                s_mantb_buf[EFF_WIDTH -: 26] = !altb ? mant2shift_o[EFF_WIDTH -: 26] : prep_mantb[EFF_WIDTH -: 26];
            end
        end
        
    end

    // Sticky Bit
    logic [EFF_WIDTH:0] mant2shift_4sticky_o;
    logic [       10:0] shiftnum_4sticky;
    logic [       10:0] minuend_for_exp;

    assign minuend_for_exp = isDouble ? 55 : 26;

    addsub #(EWIDTH) exp_diff_4sticky ( .op_a(minuend_for_exp),
                                        .op_b(exp_diff),
                                        .mode(1),
                                        .out(shiftnum_4sticky));

    b_shift #(EFF_WIDTH+1) mantshifter_4sticky ( .in(mant2shift_i),
                                                .lr(0),
                                                .m(0),
                                                .s(shiftnum_4sticky),
                                                .out(mant2shift_4sticky_o));

    always_comb begin
        if(isDouble) begin
            if (exp_diff >= 55) begin
                d_manta_buf[0] =  altb && |mant2shift_i;
                d_mantb_buf[0] = !altb && |mant2shift_i;
            end 
            else begin
                d_manta_buf[0] =  altb && |mant2shift_4sticky_o;
                d_mantb_buf[0] = !altb && |mant2shift_4sticky_o;
            end
        end
        else begin
            if (exp_diff >= 26) begin
                s_manta_buf[29] =  altb && |mant2shift_i;
                s_mantb_buf[29] = !altb && |mant2shift_i;
            end 
            else begin
                s_manta_buf[29] =  altb && |mant2shift_4sticky_o;
                s_mantb_buf[29] = !altb && |mant2shift_4sticky_o;
            end
            s_manta_buf[28:0] = 0;
            s_mantb_buf[28:0] = 0;
        end
    end         


    // EXPONENT OUTPUT
    always_comb begin
        exp_o = altb ? expb_i : expa_i;
    end

    // MANTISSA OUTPUT WITH GRS
    always_comb begin
        manta_o = isDouble ? d_manta_buf : s_manta_buf;
        mantb_o = isDouble ? d_mantb_buf : s_mantb_buf;
    end
       
endmodule