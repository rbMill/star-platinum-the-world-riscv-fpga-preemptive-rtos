`ifdef VERILATOR
    `include "src/alu_operators/leadzero.sv"
    `include "src/alu_operators/b_shift.sv"
`endif 
/*

    NOTE: 
        Unnormalized Single Precision Mantissa must fill the upper bits of the Unnormalized Input
            Example -   0x4048F5C3 (3.14) where Mantissa = 23'h48F5C3
                        Input to the normalizer : unnormalized_i = {Carry, Hidden Bit ,Mantissa, GRS, 'd0};

        Unnormalized Double Precision
                        Input to the normalizer : unnormalized_i = {Carry, Hidden Bit ,Mantissa, GRS};

*/

module normalizer #(
    parameter OPMODE        = 0,                            // 0 for Add/Sub, 1 for MUL, 2 for DIV
    parameter MWIDTH       = 52,                           // Double Precision Mantissa Width                         
    parameter EFF_WIDTH    = 1 + MWIDTH + 2,               // Hidden, Mantissa, Guard and Round
    parameter SWIDTH       = $clog2(EFF_WIDTH)             // Shift Width of the Effective Width
) 
(
    input   logic           isDouble_i,
    input   logic           isInt_n,
    input   logic [53:-3]   unnormalized_i,
    input   logic [10: 0]   old_exp_i,                // MSB accounts for the Exponent Overflow in Multiplication
    output  logic [51: 0]   normalized_o,
    output  logic [10: 0]   new_exp_o,
    output  logic [-1:-3]   grs_o
);

    // Preprocessing
    logic [52:-2]   prep_unnorm;
    always_comb begin : PREPROCESSING_FOR_SINGLE_PRECISION
        if (isDouble_i) begin
            prep_unnorm = unnormalized_i[52:-2];
        end

        // Deasserts the sticky bit to prevent it from being shifted to the upper bits
        // Sticky Bit do not go the upper bits, only guard and round bits do
        else begin
            prep_unnorm = {unnormalized_i[52 -: 26], 1'b0, unnormalized_i[-2 +: 28]};
        end                    //HBit.Mant + 2 Guard = 26                                                 
    end

    // Determines the Direction of the Shift
    logic lr;
    always_comb begin : SHIFT_DIRECTION
        lr  = unnormalized_i[53];
    end

    // Determines the Number of Leading Zero in the unnormalized_i[HIDDEN_BIT:ROUND_BIT]
    logic [SWIDTH:0]   zero_count;
    leadzero #(EFF_WIDTH) lzc ( .in(prep_unnorm),
                                .out(zero_count));

    // Assigns the number of shift neccessary for normalization
    logic [SWIDTH:0]   shift_count;
    always_comb begin : SHIFT_COUNT
        if (unnormalized_i[53] && isInt_n) begin
            if ((isDouble_i && (old_exp_i == 2046)) || (!isDouble_i && (old_exp_i == 254))) begin
                shift_count = {(SWIDTH+1){1'b1}};
            end
            else begin
                shift_count = 1;
            end
        end
        else begin
            if (old_exp_i <= zero_count) begin
                shift_count = |old_exp_i ? old_exp_i - 1 : old_exp_i;     // Old_Exp - 1 for old_exp_i > 0 since result >= 0
            end                                                     // Old_Exp w/o -1 for old_exp_i == 0, since result CANNOT be negative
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

        if (unnormalized_i[53]) begin
            if ((isDouble_i && (old_exp_i == 2046)) || (!isDouble_i && (old_exp_i == 254))) begin
                new_exp_o = {11{1'b1}};
            end
            else begin
                new_exp_o = old_exp_i + 1;
            end
        end
        else begin
            if (zero_count[SWIDTH]) begin
                new_exp_o = 0;
            end
            else begin
                if (old_exp_i <= zero_count) begin
                    new_exp_o = {10'd0, norm_buf[52]};
                end
                else begin
                    new_exp_o = old_exp_i - zero_count;
                end
            end
        end   

    end

    always_comb begin : NORMALIZED_OUTPUT
        normalized_o = (unnormalized_i[53] && 
                    ((isDouble_i && (old_exp_i == 2046)) || (!isDouble_i && (old_exp_i == 254)))
                     ) ? 0 : norm_buf[51:0];
    end
    
    always_comb begin : GRS_OUTPUT
        if (isDouble_i) begin
            grs_o[-1:-2] = norm_buf[-1:-2];
            grs_o[-3]    = unnormalized_i[53] ? |unnormalized_i[-2:-3] : unnormalized_i[-3];
        end
        else begin
            grs_o[-1:-2] = norm_buf[28 -: 2];
            grs_o[-3]    = unnormalized_i[53] ? |unnormalized_i[27 -: 2] : unnormalized_i[26];
        end
    end

endmodule