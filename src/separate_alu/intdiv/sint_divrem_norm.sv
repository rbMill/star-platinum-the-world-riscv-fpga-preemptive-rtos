module sint_divrem_norm #(
    parameter MWIDTH = 32, 
    parameter GRS_WIDTH = 3,
    parameter SWIDTH = $clog2(MWIDTH+GRS_WIDTH)
)(
    input   logic                                iter_done_i,
    input   logic [    -1 :                 -32] opa_i,
    input   logic [    -1 :                 -32] opb_i,
    input   logic [     0 : -(MWIDTH+GRS_WIDTH)] num_i,
    input   logic [    12 :                   0] interm_exp_i,
    output  logic [SWIDTH :                   0] num_lzc_o,
    output  logic [SWIDTH :                   0] den_lzc_o,
    output  logic [     0 : -(MWIDTH+GRS_WIDTH)] numshift_o,
    output  logic [     0 : -(MWIDTH+GRS_WIDTH)] denshift_o,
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
        denorm_done_o = iter_done_i;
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
        if ( iter_done_i ) begin                                     
            numshift_i      = num_i;                                          
            numshift_count  = interm_exp_i[11:0];           // Shifts the Quotient until only the integer part is left 
            numshift_dir    = 1;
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
        if ( iter_done_i ) begin                                     
            denshift_i      = num_i;                                          
            denshift_count  = interm_exp_i[11:0];           // Shifts the Quotient until only the integer part is left 
            denshift_dir    = 1;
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

    /********************************************************************
                           END OF BARREL SHIFTING
    ********************************************************************/


endmodule