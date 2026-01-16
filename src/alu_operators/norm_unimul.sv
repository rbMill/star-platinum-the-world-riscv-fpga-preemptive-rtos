`ifdef VERILATOR
    `include "src/alu_operators/leadzero.sv"
    `include "src/alu_operators/b_shift.sv"
`endif 

module norm_unimul ( input  logic           isDouble,
                     input  logic [52:-53]  unnormalized,
                     input  logic [10:0]    old_exp,
                     output logic [51:0]    normalized,
                     output logic [10:0]    new_exp,
                     output logic [-1:-3]   grs_o);

    logic lr;
    always_comb begin : SHIFT_DIRECTION
        lr  = isDouble ? unnormalized[52] : unnormalized[23];
    end

    logic [6:0]   zero_count;
    leadzero #(106) lzc ( .in(unnormalized),
                          .out(zero_count));

    logic [6:0]   shift_count;
    always_comb begin : SHIFT_COUNT
        if (unnormalized[52]) begin
            if ((isDouble && (old_exp == 2046)) || (!isDouble && (old_exp == 254))) begin
                shift_count = {(7){1'b1}}; //NOT SURE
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

    logic [51:-52] norm_buf;
    b_shift #(106) bshift (   .in(unnormalized),
                              .lr(lr),
                              .s(shift_count),
                              .m(0),
                              .out(norm_buf));

    always_comb begin : NEW_EXP_OUTPUT

        if (unnormalized[52]) begin
            if ((isDouble && (old_exp == 2046)) || (!isDouble && (old_exp == 254))) begin
                new_exp = {11{1'b1}};
            end
            else begin
                new_exp = old_exp + 1;
            end
        end
        else begin
            if (zero_count[6]) begin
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
                     ) ? 0 : norm_buf[50:0];
    end
    
    always_comb begin : GRS_OUTPUT
            grs_o[-1:-3] = norm_buf[-1:-2];
    end

endmodule