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

module fma_norm (
    input   logic           isDouble_i,
    input   logic [ 1:-107] unnormalized_i,
    input   logic [12:   0] old_exp_i,                // MSB accounts for the Exponent Overflow in Multiplication
    input   logic           isSubnormFromNegExp_i,
    output  logic [51:   0] normalized_o,
    output  logic [10:   0] new_exp_o,
    output  logic [-1:  -3] grs_o
);
    localparam SWIDTH = $clog2(109);

    // Preprocessing
    logic [0:-106] prep_unnorm;
    always_comb begin : PREPROCESSING_FOR_SINGLE_PRECISION
        if (isDouble_i) begin
            prep_unnorm = unnormalized_i[0:-106];
        end

        // Deasserts the sticky bit to prevent it from being shifted to the upper bits
        // Sticky Bit do not go the upper bits, only guard and round bits do
        else begin
            prep_unnorm = {unnormalized_i[0 -: 49], 58'd0};
        end                    //HBit.Mant + 2 Guard = 26                                                 
    end

    // Determines the Direction of the Shift
    logic lr;
    always_comb begin : SHIFT_DIRECTION
        lr  = unnormalized_i[1] || isSubnormFromNegExp_i;
        // lr  = unnormalized_i[1] || (unnormalized_i[0] && ~|old_exp_i) ;
    end

    // Determines the Number of Leading Zero in the unnormalized_i[HIDDEN_BIT:ROUND_BIT]
    logic [SWIDTH:0]   zero_count;
    leadzero #(107) lzc ( .in(prep_unnorm),
                            .out(zero_count));

    // Assigns the number of shift neccessary for normalization
    logic [SWIDTH:0]   shift_count;
    always_comb begin : SHIFT_COUNT
        if (unnormalized_i[1]) begin
            if ((isDouble_i && (old_exp_i >= 2046)) || (!isDouble_i && (old_exp_i >= 254))) begin
                shift_count = {(SWIDTH+1){1'b1}};
            end
            else begin
                shift_count = 1;
            end
        end
        // else if (( unnormalized_i[0] && ~|old_exp_i)) begin
        //     shift_count = 1;
        // end
        else begin
            if (old_exp_i <= zero_count) begin
                shift_count = |old_exp_i ? old_exp_i - 1 : old_exp_i + isSubnormFromNegExp_i;   // Old_Exp - 1 for old_exp_i > 0 since result >= 0
            end                                                         // Old_Exp w/o -1 for old_exp_i == 0, since result CANNOT be negative
            else begin
                shift_count = zero_count;
            end
        end
    end

    logic [0:-106] norm_buf;
    b_shift #(107) bshift ( .in(prep_unnorm),
                            .lr(lr),
                            .s(shift_count),
                            .m(0),
                            .out(norm_buf));
    
    always_comb begin : NEW_EXP_OUTPUT

        if ( ( unnormalized_i[1]    && (((isDouble_i && (old_exp_i == 2046)) || (!isDouble_i && (old_exp_i == 254))))) || 
             (|unnormalized_i[1:0]  && (( isDouble_i && (old_exp_i == 2047)) || (!isDouble_i && (old_exp_i == 255))))  ||
                                        ( isDouble_i && (old_exp_i  > 2047)) || (!isDouble_i && (old_exp_i  > 255))) begin
            new_exp_o = {11{1'b1}};
        end
        else if (unnormalized_i[1]) begin
            new_exp_o = old_exp_i + 1;
        end
        else begin
            if (zero_count[SWIDTH]) begin
                new_exp_o = 0;
            end
            else begin
                if (old_exp_i <= zero_count) begin
                    new_exp_o = {10'd0, norm_buf[0]};
                end
                else begin
                    new_exp_o = old_exp_i - zero_count;
                end
            end
        end   

    end

    always_comb begin : NORMALIZED_OUTPUT
        normalized_o = (unnormalized_i[1] && 
                    ((isDouble_i && (old_exp_i >= 2046)) || (!isDouble_i && (old_exp_i >= 254)))
                     ) ? 0 : norm_buf[-1:-52];
    end
    
    always_comb begin : GRS_OUTPUT
        if (isDouble_i) begin
            grs_o[-1:-2] = norm_buf[-53 : -54];
            grs_o[-3]    = unnormalized_i[1] ? |unnormalized_i[-54:-107] : |norm_buf[-55:-106] || unnormalized_i[-107];
        end
        else begin
            grs_o[-1:-2] = norm_buf[-24 : -25];
            grs_o[-3]    = unnormalized_i[1] ? |unnormalized_i[-25:-107] : |norm_buf[-26:-106] || unnormalized_i[-49];
        end
    end

endmodule