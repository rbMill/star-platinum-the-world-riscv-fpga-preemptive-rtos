`ifdef VERILATOR
    `include "src/alu_operators/leadzero.sv"
    `include "src/alu_operators/b_shift.sv"
`endif 

module norm_unimul ( input  logic           isDouble,
                     input  logic [52:-53]  unnormalized,
                     input  logic [12:0]    old_exp,
                     output logic [51:0]    normalized,
                     output logic [10:0]    new_exp,
                     output logic [-1:-3]   grs_o);

    logic [52:-53] unnorm_processed;
    always_comb begin : INPUT_PREPROCESSING
        unnorm_processed = isDouble ? unnormalized : {unnormalized[-6:-53], 29'd0};
    end

    logic lr;
    always_comb begin : SHIFT_DIRECTION
        lr  = unnorm_processed[52] | old_exp[12];
    end

    logic [6:0]   zero_count;
    leadzero #(105) lzc ( .in(unnorm_processed [51:-53]),
                          .out(zero_count));
    
    logic [6:0]   shift_count;
    logic [12:0]  norm_exp;
    logic [52:-53] norm_buf;
    b_shift #(106) bshift (   .in(unnormalized),
                              .lr(lr),
                              .s(shift_count),
                              .m(0),
                              .out(norm_buf));

    logic [12:0] abs_exp;
    always_comb begin : NORMALIZATION
        if (old_exp[12]) begin
            abs_exp = ~old_exp + 1;

            if (abs_exp < 54) begin
                shift_count = abs_exp;
                norm_exp = old_exp + shift_count;
                normalized = norm_buf[51:0];
                grs_o[-1:-2] = norm_buf[-1:-2];
                grs_o[-3] = |norm_buf[-3:-53];
            end
            else begin
                shift_count = {7{1'b1}};
                norm_exp = 0;
                normalized = 52'd0;
                grs_o[-1:-3] = 3'b001;
            end
        end
        else begin

            if (|old_exp) begin
                
                if (unnorm_processed[52]) begin
                    shift_count = 1;
                    norm_exp = old_exp + 1;
                    normalized = norm_buf[50:-1];
                    grs_o[-1:-2] = norm_buf[-2:-3];
                    grs_o[-3] = |norm_buf[-4:-53];
                end
                else begin
                    if (old_exp < zero_count) begin
                        shift_count = old_exp;
                        norm_exp = old_exp - shift_count;
                        normalized = norm_buf[51:0];
                        grs_o[-1:-2] = norm_buf[-1:-2];
                        grs_o[-3] = |norm_buf[-3:-53];    
                    end
                    else if (old_exp == zero_count) begin
                        shift_count = zero_count;
                        norm_exp = 0;
                        normalized = norm_buf[51:0];
                        grs_o[-1:-2] = norm_buf[-1:-2];
                        grs_o[-3] = |norm_buf[-3:-53];    
                    end
                    else begin
                        shift_count = zero_count;
                        norm_exp = old_exp - shift_count;
                        normalized = norm_buf[50:-1];
                        grs_o[-1:-2] = norm_buf[-2:-3];
                        grs_o[-3] = |norm_buf[-4:-53];
                    end
                end
            end
            else begin
                if (unnorm_processed[52]) begin
                    shift_count = 1;
                    norm_exp = 1;
                    normalized = norm_buf[50:-1];
                    grs_o[-1:-2] = norm_buf[-2:-3];
                    grs_o[-3] = |norm_buf[-4:-53];
                end
                else begin
                   shift_count = 0;
                    norm_exp = old_exp;
                    normalized = norm_buf[51:0];
                    grs_o[-1:-2] = norm_buf[-1:-2];
                    grs_o[-3] = |norm_buf[-3:-53];
                end
            end
        end
    end

    always_comb begin : NEW_EXP
        if (norm_exp > 2046) begin
           new_exp = {11{1'b1}};
        end
        else begin
           new_exp = norm_exp[10:0]; 
        end
    end

endmodule