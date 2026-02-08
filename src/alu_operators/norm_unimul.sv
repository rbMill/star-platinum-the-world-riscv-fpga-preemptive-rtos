`ifdef VERILATOR
    `include "src/alu_operators/leadzero.sv"
    `include "src/alu_operators/b_shift.sv"
`endif 

module norm_unimul ( input  logic           isDouble_i,
                     input  logic [52:-53]  unnormalized_i,
                     input  logic [12:0]    old_exp_i,
                     output logic [51:0]    normalized_o,
                     output logic [10:0]    new_exp_o,
                     output logic [-1:-3]   grs_o);

    logic [52:-53] unnorm_processed;
    always_comb begin : INPUT_PREPROCESSING
        unnorm_processed = isDouble_i ? unnormalized_i : {unnormalized_i[-6:-53], 58'd0};
    end

    logic lr;
    always_comb begin : SHIFT_DIRECTION
        lr  = unnorm_processed[52] || (old_exp_i[12]);
    end

    logic [6:0]   zero_count;
    leadzero #(105) lzc ( .in(unnorm_processed [51:-53]),
                          .out(zero_count));
    
    logic [6:0]   shift_count;
    logic [12:0]  norm_exp;
    logic [52:-53] norm_buf;
    b_shift #(106) bshift (   .in(unnorm_processed),
                              .lr(lr),
                              .s(shift_count),
                              .m(0),
                              .out(norm_buf));

    logic [12:0] abs_exp;
    always_comb begin : NORMALIZATION
        if (old_exp_i[12]) begin
            abs_exp = ~old_exp_i + 1;

            if ( (isDouble_i && abs_exp < 54) || (!isDouble_i && abs_exp < 25)) begin
                shift_count = abs_exp;
                norm_exp = old_exp_i + shift_count;
                normalized_o = isDouble_i ? norm_buf[51:0] : {norm_buf[51-:23], 29'd0};
                grs_o[-1:-2] = isDouble_i ? norm_buf[-1:-2] : norm_buf[28:27];
                grs_o[-3] = isDouble_i ? |norm_buf[-3:-53] : |norm_buf[26:-53];
            end
            else begin
                shift_count = {7{1'b1}};
                norm_exp = 0;
                normalized_o = 52'd0;
                grs_o[-1:-3] = 3'b001;
            end
        end
        else begin

            if (|old_exp_i) begin
                
                if (unnorm_processed[52]) begin
                    shift_count = 1;
                    norm_exp = old_exp_i + 1;
                    normalized_o = isDouble_i ? norm_buf[50:-1] : {norm_buf[50-:23], 29'd0};
                    grs_o[-1:-2] = isDouble_i ? norm_buf[-2:-3] : norm_buf[27:26];
                    grs_o[-3] = isDouble_i ? |norm_buf[-4:-53] : |norm_buf[25:-53];
                end
                else begin
                    if (old_exp_i < zero_count) begin
                        shift_count = old_exp_i;
                        norm_exp = old_exp_i - shift_count;
                        normalized_o = isDouble_i ? norm_buf[51:0] : {norm_buf[51-:23], 29'd0};
                        grs_o[-1:-2] = isDouble_i ? norm_buf[-1:-2] : norm_buf[28:27];
                        grs_o[-3] = isDouble_i ? |norm_buf[-3:-53] : |norm_buf[26:-53];    
                    end
                    else if (old_exp_i == zero_count) begin
                        shift_count = zero_count;
                        norm_exp = 0;
                        normalized_o = isDouble_i ? norm_buf[51:0] : {norm_buf[51-:23], 29'd0};
                        grs_o[-1:-2] = isDouble_i ? norm_buf[-1:-2] : norm_buf[28:27];
                        grs_o[-3] = isDouble_i ? |norm_buf[-3:-53] : |norm_buf[26:-53];    
                    end
                    else begin
                        shift_count = zero_count;
                        norm_exp = old_exp_i - shift_count;
                        normalized_o = isDouble_i ? norm_buf[50:-1] : {norm_buf[50-:23], 29'd0};
                        grs_o[-1:-2] = isDouble_i ? norm_buf[-2:-3] : norm_buf[27:26];
                        grs_o[-3] = isDouble_i ? |norm_buf[-4:-53] : |norm_buf[25:-53];
                    end
                end
            end
            else begin
                if (unnorm_processed[52]) begin
                    shift_count = 1;
                    norm_exp = 1;
                    normalized_o = isDouble_i ? norm_buf[50:-1] : {norm_buf[50-:23], 29'd0};
                    grs_o[-1:-2] = isDouble_i ? norm_buf[-2:-3] : norm_buf[27:26];
                    grs_o[-3] = isDouble_i ? |norm_buf[-4:-53] : |norm_buf[25:-53];
                end
                else begin
                    shift_count = 0;
                    norm_exp = old_exp_i;
                    normalized_o = isDouble_i ? norm_buf[51:0] : {norm_buf[51-:23], 29'd0};
                    grs_o[-1:-2] = isDouble_i ? norm_buf[-1:-2] : norm_buf[28:27];
                    grs_o[-3] = isDouble_i ? |norm_buf[-3:-53] : |norm_buf[26:-53]; 
                end
            end
        end
    end

    always_comb begin : NEW_EXP
        if ((isDouble_i && norm_exp > 2046) || (!isDouble_i && norm_exp > 254)) begin
           new_exp_o = {11{1'b1}};
        end
        else begin
           new_exp_o = norm_exp[10:0]; 
        end
    end

endmodule