`ifdef VERILATOR
    `include "src/alu_operators/b_shift.sv"
    `include "src/alu_operators/addsub.sv"
    `include "src/alu_operators/magcomp.sv"
`endif 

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
    parameter  MWIDTH      = 52*FACTOR,                    // Double Precision Mantissa Width                         
    parameter  EWIDTH      = 11,                           // Double Precision Exponent Width
    parameter  GRSWIDTH    = 3,                            // Guard, Round, Sticky Bit
    parameter  EFF_WIDTH   = MWIDTH + GRSWIDTH            // Mantissa, GRS Bits
) (
    input   logic               isDouble_i,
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
    logic hbita;
    logic hbitb;
    always_comb begin
        hbita       = |expa_i;
        hbitb       = |expb_i;
        prep_manta  = isDouble_i ? {hbita, manta_i, 3'd0} : {hbita, manta_i[MWIDTH-1 -: 23], 3'd0, 29'd0};
        prep_mantb  = isDouble_i ? {hbitb, mantb_i, 3'd0} : {hbitb, mantb_i[MWIDTH-1 -: 23], 3'd0, 29'd0};
    end            

    // COMPARES THE EXPONENT
    logic altb;
    magcomp #(EWIDTH) exp_comp (.opa_i(expa_i),
                                .opb_i(expb_i),
                                .lt_o(altb));

    // GETS THE EXPONENT DIFFERENCE
    logic [10:0] exp_high;
    logic [10:0] exp_low;
    logic [10:0] eff_expa_i;
    logic [10:0] eff_expb_i;
    logic [10:0] exp_diff;
    always_comb begin
        eff_expa_i = hbita ? expa_i : 1;
        eff_expb_i = hbitb ? expb_i : 1;
        exp_low  =   altb ? eff_expa_i : eff_expb_i;
        exp_high =  !altb ? eff_expa_i : eff_expb_i; 
    end

    addsub #(EWIDTH) exp_subtractor (   .opa_i(exp_high),
                                        .opb_i(exp_low),
                                        .mode_i(1),
                                        .out(exp_diff));

    // ALIGNS THE MANTISSA OF THE LOWER EXPONENT TO THE HIGHER EXPONENT
    logic [EFF_WIDTH:0] mant2shift_i;
    logic [EFF_WIDTH:0] mant2shift_o;
    always_comb begin
        mant2shift_i = altb ? prep_manta : prep_mantb;
    end

    logic exp_diff_gteq_mantcount;
    assign exp_diff_gteq_mantcount = isDouble_i ? (exp_diff >= 55) : (exp_diff >= 26);

    b_shift #(EFF_WIDTH+1) mant_shifter (.in(mant2shift_i),
                                        .lr(1),
                                        .m(0),
                                        .s( exp_diff_gteq_mantcount ? 63 : exp_diff ),
                                        .out(mant2shift_o));


    // Without these Buffers, Implementation Error Occurs due to Multiple Driver on the Output Mantissas
    logic [EFF_WIDTH:0] manta_buf;
    logic [EFF_WIDTH:0] mantb_buf;


    // Sticky Bit
    logic [EFF_WIDTH:0] mant2shift_4sticky_o;
    logic [       10:0] shiftnum_4sticky;
    logic [       10:0] minuend_for_exp;

    assign minuend_for_exp = isDouble_i ? 55 : 26;

    addsub #(EWIDTH) exp_diff_4sticky ( .opa_i(minuend_for_exp),
                                        .opb_i(exp_diff),
                                        .mode_i(1),
                                        .out(shiftnum_4sticky));

    b_shift #(EFF_WIDTH+1) mantshifter_4sticky ( .in(mant2shift_i),
                                                .lr(0),
                                                .m(0),
                                                .s( exp_diff_gteq_mantcount ? 0 : shiftnum_4sticky ),
                                                .out(mant2shift_4sticky_o));

    // MANTISSA & GRS LOGIC
    always_comb begin
        if (isDouble_i) begin
            // Mantissa with Guard and Round Bit
            manta_buf[EFF_WIDTH: 1] =  altb ? mant2shift_o[EFF_WIDTH: 1] : prep_manta[EFF_WIDTH: 1];
            mantb_buf[EFF_WIDTH: 1] = !altb ? mant2shift_o[EFF_WIDTH: 1] : prep_mantb[EFF_WIDTH: 1];

            // Sticky Bit
            manta_buf[0] =  altb && |mant2shift_4sticky_o;
            mantb_buf[0] = !altb && |mant2shift_4sticky_o;
        end
        else begin
            // Mantissa with Guard and Round Bit
            manta_buf[EFF_WIDTH -: 26] =  altb ? mant2shift_o[EFF_WIDTH -: 26] : prep_manta[EFF_WIDTH -: 26];
            mantb_buf[EFF_WIDTH -: 26] = !altb ? mant2shift_o[EFF_WIDTH -: 26] : prep_mantb[EFF_WIDTH -: 26];

            // Sticky Bit
            manta_buf[29] =  altb && |mant2shift_4sticky_o;
            mantb_buf[29] = !altb && |mant2shift_4sticky_o;
            manta_buf[28:0] = 0;
            mantb_buf[28:0] = 0;
        end
    end

    // EXPONENT OUTPUT
    always_comb begin
        exp_o = altb ? expb_i : expa_i;
    end

    // MANTISSA OUTPUT WITH GRS
    always_comb begin
        manta_o = manta_buf;
        mantb_o = mantb_buf;
    end
       
endmodule