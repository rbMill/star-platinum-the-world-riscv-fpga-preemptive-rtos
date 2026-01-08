`ifdef VERILATOR
    `include "src/alu_operators/leadzero.sv"
    `include "src/alu_operators/b_shift.sv"
`endif 
/*

    NOTE: 
        Unnormalized Single Precision Mantissa must fill the upper bits of the Unnormalized Input
            Example -   0x4048F5C3 (3.14) where Mantissa = 23'h48F5C3
                        Input to the normalizer : unnormalized = {Carry, Hidden Bit ,Mantissa, GRS, 'd0};

        Unnormalized Double Precision
                        Input to the normalizer : unnormalized = {Carry, Hidden Bit ,Mantissa, GRS};

*/

module normalizer #(
    parameter FACTOR        = 1,
    localparam MWIDTH       = 52*FACTOR,                    // Double Precision Mantissa Width                         
    localparam SM_WIDTH     = 23*FACTOR,                    // Single Precision Mantissa Width                 
    localparam EWIDTH       = 11,                           // Double Precision Exponent Width
    localparam GRSWIDTH     = 3,                            // Guard, Round, Sticky Bit
    localparam EFF_WIDTH    = MWIDTH + GRSWIDTH,            // Hidden, Mantissa, Guard and Round
    localparam SWIDTH       = $clog2(EFF_WIDTH),            // Shift Width of the Effective Width
    localparam FULL_WIDTH   = 2 + MWIDTH + GRSWIDTH         // Carry, Hidden, Mantissa, GRS
) 
(
    input  logic                    isDouble,
    input  logic [FULL_WIDTH-1:0]   unnormalized,
    input  logic [    EWIDTH  :0]   old_exp,                // MSB accounts for the Exponent Overflow in Multiplication
    output logic [          51:0]   normalized,
    output logic [    EWIDTH-1:0]   new_exp,
    output logic [  GRSWIDTH-1:0]   grs_o
);

    logic                   lr;
    logic [     SWIDTH:0]   zero_count;
    logic [     SWIDTH:0]   shift_count;
    logic [EFF_WIDTH-1:0]   prep_unnormalized;
    logic [EFF_WIDTH-1:0]   bshift_out;

    leadzero #(EFF_WIDTH) lzc ( .in(prep_unnormalized),
                                .out(zero_count));

    b_shift #(EFF_WIDTH) bshift (   .in(prep_unnormalized),
                                    .s (shift_count),
                                    .lr(lr),
                                    .m (0),
                                    .out(bshift_out));    

    // If there is a Carry, the input is right shifted
    // Otherwise, left shifted
    always_comb begin : SHIFT_DIRECTION
        lr = unnormalized[FULL_WIDTH-1];
    end    

    always_comb begin : SINGLE_PRECISION_PREPROCESSING
        if (isDouble) begin
            prep_unnormalized = unnormalized[FULL_WIDTH-2 -: ( MWIDTH + GRSWIDTH )];  // Truncates the MSB and Sticky Bit
        end
        else begin
            prep_unnormalized = {unnormalized[FULL_WIDTH-2 -: ( SM_WIDTH + GRSWIDTH )], {(EFF_WIDTH - SM_WIDTH - GRSWIDTH){1'b0}}};
        end
    end

    always_comb begin : NUMBER_OF_SHIFTS
        // OVERFLOW
        if ((isDouble && (old_exp > 2046)) || (!isDouble && (old_exp > 254))) begin
            shift_count = 0;
        end
        
        // WITH CIN
        else if (unnormalized[FULL_WIDTH-1]) begin
            if ((isDouble && (old_exp == 2046)) || (!isDouble && (old_exp == 254))) begin
                shift_count = 0;
            end
            else begin
                shift_count = 1;
            end
        end

        // NO CIN
        else begin
            if (!zero_count[SWIDTH] && (old_exp > zero_count)) begin
                shift_count = zero_count;
            end
            else if (!zero_count[SWIDTH] && (old_exp <= zero_count)) begin
                shift_count = old_exp;
            end
            else begin
                shift_count = 0;
            end
        end
    end

    always_comb begin   : NEW_EXP_OUTPUT

        // OVERFLOW
        if ((isDouble && (old_exp > 2046)) || (!isDouble && (old_exp > 254))) begin
            // normalized  = 0;
            new_exp     = {EWIDTH{1'b1}};
        end
        
        // WITH CIN
        else if (unnormalized[FULL_WIDTH-1]) begin
            if ((isDouble && (old_exp == 2046)) || (!isDouble && (old_exp == 254))) begin
                // normalized  = 0;
                new_exp     = {EWIDTH{1'b1}};
            end
            else begin
                // normalized  = bshift_out[EFF_WIDTH-2 -: 52];
                new_exp     = old_exp + 1;
            end
        end

        // NO CIN
        else begin
            if (!zero_count[SWIDTH] && (old_exp > zero_count)) begin
                // normalized  = bshift_out[EFF_WIDTH-2 -: 52];
                new_exp     = old_exp - zero_count;
            end
            // else if (!zero_count[SWIDTH] && (old_exp <= zero_count)) begin
            //     // normalized  = bshift_out[EFF_WIDTH-2 -: 52];
            //     new_exp     = 0;
            // end
            else begin
                // normalized  = 0;
                new_exp     = 0;    
            end
        end
    end                 : NEW_EXP_OUTPUT

    always_comb begin   : NORMALIZED_OUTPUT
        if (&new_exp) begin
            normalized = 0;
        end
        else if (~|new_exp) begin
            normalized = unnormalized[EFF_WIDTH-2 -: 52];
        end
        else begin
            normalized = bshift_out[EFF_WIDTH-2 -: 52];
        end
    end                 : NORMALIZED_OUTPUT

    generate
        if (FACTOR == 1) begin  : FACTOR_EQ_1
            always_comb begin   : GRS_OUTPUT
                // OVERFLOW
                if ((isDouble && (old_exp > 2046)) || (!isDouble && (old_exp > 254))) begin
                    grs_o       = 3'd0;
                end
                
                // WITH CIN
                else if (unnormalized[FULL_WIDTH-1]) begin
                    if ((isDouble && (old_exp == 2046)) || (!isDouble && (old_exp == 254))) begin
                        grs_o       = 3'd0;
                    end
                    else begin
                        if (isDouble) begin
                            grs_o[2:1]  = bshift_out[1:0];  // Gets the Normalized Guard and Round Bits (Double)
                            grs_o[0]    = |unnormalized[1:0];  // If sticky bit is set, it stays, otherwise...
                                                                            // it gets the Unnormalized Round Bit (Double)
                        end
                        else begin
                            grs_o[2:1]  = bshift_out[30:29];              // Gets the Normalized Guard and Round Bits (Single)
                            grs_o[0]    = |unnormalized[30:29];           // If sticky bit is set, it stays, otherwise...
                                                                            // it gets the Unnormalized Round Bit (Double)
                        end
                    end
                end

                // NO CIN
                else begin
                    if (!zero_count[SWIDTH] && (old_exp > zero_count)) begin
                        if (isDouble) begin
                            grs_o[2:1]  = bshift_out[1:0];               // Gets the Normalized Guard and Round Bits (Double)
                            grs_o[0]    = unnormalized[0];                  // Gets the Unnormalized Sticky Bit (Double)
                        end
                        else begin
                            grs_o[2:1]  = bshift_out[30:29];              // Gets the Normalized Guard and Round Bits (Single)
                            grs_o[0]    = unnormalized[29];                 // Gets the Unnormalized Sticky Bit (Single)
                        end
                    end
                    else if (!zero_count[SWIDTH] && (old_exp <= zero_count)) begin
                        if (isDouble) begin
                            grs_o[2:1]  = bshift_out[1:0];              // Gets the Normalized Guard and Round Bits (Double)
                            grs_o[0]    = unnormalized[0];                  // Gets the Unnormalized Sticky Bit (Double)
                        end
                        else begin
                            grs_o[2:1]  = bshift_out[30:29];              // Gets the Normalized Guard and Round Bits (Single)
                            grs_o[0]    = unnormalized[29];                 // Gets the Unnormalized Sticky Bit (Single)
                        end
                    end
                    else begin
                        grs_o[2:1]  = 2'd0;
                        if (isDouble) begin
                            grs_o[0]    = unnormalized[0];                  // Gets the Unnormalized Sticky Bit (Double)
                        end
                        else begin
                            grs_o[0]    = unnormalized[29];                 // Gets the Unnormalized Sticky Bit (Single)
                        end            
                    end
                end
            end                 : GRS_OUTPUT       
        end                     : FACTOR_EQ_1

        else begin              : FACTOR_GT_1
            always_comb begin   : GRS_OUTPUT
                // OVERFLOW
                if ((isDouble && (old_exp > 2046)) || (!isDouble && (old_exp > 254))) begin
                    grs_o       = 3'd0;
                end
                
                // WITH CIN
                else if (unnormalized[FULL_WIDTH-1]) begin
                    if ((isDouble && (old_exp == 2046)) || (!isDouble && (old_exp == 254))) begin
                        grs_o       = 3'd0;
                    end
                    else begin
                        if (isDouble) begin
                            grs_o[2:1]  = bshift_out[53:52];            // Gets the Normalized Guard and Round Bits (Double)
                            grs_o[0]    = |unnormalized[53:0];          // If sticky bit is set, it stays, otherwise...
                                                                        // it gets the Unnormalized Round Bit (Double)
                        end
                        else begin
                            grs_o[2:1]  = bshift_out[82:81];            // Gets the Normalized Guard and Round Bits (Single)
                            grs_o[0]    = |unnormalized[82:0];          // If sticky bit is set, it stays, otherwise...
                                                                        // it gets the Unnormalized Round Bit (Double)
                        end
                    end
                end

                // NO CIN
                else begin
                    if (!zero_count[SWIDTH] && (old_exp > zero_count)) begin
                        if (isDouble) begin
                            grs_o[2:1]  = bshift_out[53:52];              // Gets the Normalized Guard and Round Bits (Double)
                            grs_o[0]    = |unnormalized[52:0];            // Gets the Unnormalized Sticky Bit (Double)
                        end
                        else begin
                            grs_o[2:1]  = bshift_out[82:81];              // Gets the Normalized Guard and Round Bits (Single)
                            grs_o[0]    = |unnormalized[81:0];            // Gets the Unnormalized Sticky Bit (Single)
                        end
                    end
                    else if (!zero_count[SWIDTH] && (old_exp <= zero_count)) begin
                        if (isDouble) begin
                            grs_o[2:1]  = bshift_out[53:52];              // Gets the Normalized Guard and Round Bits (Double)
                            grs_o[0]    = |unnormalized[52:0];            // Gets the Unnormalized Sticky Bit (Double)
                        end
                        else begin
                            grs_o[2:1]  = bshift_out[82:81];              // Gets the Normalized Guard and Round Bits (Single)
                            grs_o[0]    = |unnormalized[81:0];            // Gets the Unnormalized Sticky Bit (Single)
                        end
                    end
                    else begin
                        grs_o[2:1]  = 2'd0;
                        if (isDouble) begin
                            grs_o[0]    = |unnormalized[52:0];                  // Gets the Unnormalized Sticky Bit (Double)
                        end
                        else begin
                            grs_o[0]    = |unnormalized[81:0];                 // Gets the Unnormalized Sticky Bit (Single)
                        end            
                    end
                end
            end                 : GRS_OUTPUT                 
        end                     : FACTOR_GT_1
    endgenerate


endmodule