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
    parameter OPMODE        = 0,                            // 0 for Add/Sub, 1 for MUL, 2 for DIV
    parameter MWIDTH       = 52,                           // Double Precision Mantissa Width                         
    parameter EFF_WIDTH    = 1 + MWIDTH + 2,               // Hidden, Mantissa, Guard and Round
    parameter SWIDTH       = $clog2(EFF_WIDTH)             // Shift Width of the Effective Width
) 
(
    input   logic           isDouble,
    input   logic           isInt_n,
    input   logic [53:-3]   unnormalized,
    input   logic [10: 0]   old_exp,                // MSB accounts for the Exponent Overflow in Multiplication
    output  logic [51: 0]   normalized,
    output  logic [10: 0]   new_exp,
    output  logic [-1:-3]   grs_o
);

    // Preprocessing
    logic [52:-2]   prep_unnorm;
    always_comb begin : PREPROCESSING_FOR_SINGLE_PRECISION
        if (isDouble) begin
            prep_unnorm = unnormalized[52:-2];
        end

        // Deasserts the sticky bit to prevent it from being shifted to the upper bits
        // Sticky Bit do not go the upper bits, only guard and round bits do
        else begin
            prep_unnorm = {unnormalized[52 -: 26], 1'b0, unnormalized[-2 +: 28]};
        end                    //HBit.Mant + 2 Guard = 26                                                 
    end

    // Determines the Direction of the Shift
    logic lr;
    always_comb begin : SHIFT_DIRECTION
        lr  = unnormalized[53];
    end

    // Determines the Number of Leading Zero in the unnormalized[HIDDEN_BIT:ROUND_BIT]
    logic [SWIDTH:0]   zero_count;
    leadzero #(EFF_WIDTH) lzc ( .in(prep_unnorm),
                                .out(zero_count));

    // Assigns the number of shift neccessary for normalization
    logic [SWIDTH:0]   shift_count;
    always_comb begin : SHIFT_COUNT
        if (unnormalized[53] && isInt_n) begin
            if ((isDouble && (old_exp == 2046)) || (!isDouble && (old_exp == 254))) begin
                shift_count = {(SWIDTH+1){1'b1}};
            end
            else begin
                shift_count = 1;
            end
        end
        else begin
            if (old_exp <= zero_count) begin
                shift_count = |old_exp ? old_exp - 1 : old_exp;     // Old_Exp - 1 for old_exp > 0 since result >= 0
            end                                                     // Old_Exp w/o -1 for old_exp == 0, since result CANNOT be negative
            else begin
                shift_count = zero_count;
            end
        end
    end

    logic [52:-2] norm_buf;
    b_shift #(EFF_WIDTH) bshift (   .in(prep_unnorm),
                                    .lr(lr),
                                    .s(shift_count),
                                    .m(0),
                                    .out(norm_buf));
    
    always_comb begin : NEW_EXP_OUTPUT

        if (unnormalized[53]) begin
            if ((isDouble && (old_exp == 2046)) || (!isDouble && (old_exp == 254))) begin
                new_exp = {11{1'b1}};
            end
            else begin
                new_exp = old_exp + 1;
            end
        end
        else begin
            if (zero_count[SWIDTH]) begin
                new_exp = 0;
            end
            else begin
                if (old_exp <= zero_count) begin
                    new_exp = {10'd0, norm_buf[52]};
                end
                else begin
                    new_exp = old_exp - zero_count;
                end
            end
        end   

    end

    always_comb begin : NORMALIZED_OUTPUT
        normalized = (unnormalized[53] && 
                    ((isDouble && (old_exp == 2046)) || (!isDouble && (old_exp == 254)))
                     ) ? 0 : norm_buf[51:0];
    end
    
    always_comb begin : GRS_OUTPUT
        if (isDouble) begin
            grs_o[-1:-2] = norm_buf[-1:-2];
            grs_o[-3]    = unnormalized[53] ? |unnormalized[-2:-3] : unnormalized[-3];
        end
        else begin
            grs_o[-1:-2] = norm_buf[28 -: 2];
            grs_o[-3]    = unnormalized[53] ? |unnormalized[27 -: 2] : unnormalized[26];
        end
    end

endmodule