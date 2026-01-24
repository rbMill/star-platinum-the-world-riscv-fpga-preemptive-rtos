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
        lr  = unnorm_processed[52];
    end

    logic [6:0]   zero_count;
    leadzero #(105) lzc ( .in(unnorm_processed [51:-53]),
                          .out(zero_count));

   logic [6:0] shift_count;
   logic [12:0] norm_exp;
   logic [52:-53] norm_buf;
    always_comb begin : INITIAL_NORMALIZATION
        if (unnorm_processed[52]) begin
            shift_count = 1;
            norm_exp = old_exp + 1;
        end
        else begin
            if (~|unnorm_processed[52:51]) begin
                shift_count = zero_count;
                norm_exp = old_exp - shift_count;
            end
            else begin
                shift_count = 0;
                norm_exp = old_exp;
            end
        end
    end

    b_shift #(106) norm_buffer (   .in(unnorm_processed),
                              .lr(lr),
                              .s(shift_count),
                              .m(0),
                              .out(norm_buf));


    logic [52:-53] z_or_subnorm;
    logic [12:0] shift;
    always_comb begin : CLASSIFICATION
        if ((~norm_exp[12]) && (norm_exp >= 2047)) begin
            new_exp = 11'b11111111111;
            normalized = 52'd0;
        end
        else if (norm_exp[12]) begin
            shift = (~norm_exp) + 1;
            new_exp = |z_or_subnorm ? (norm_exp + shift) : 11'd0;
            normalized = z_or_subnorm[52:1]; 
        end
        else if ((~norm_exp[12]) && (norm_exp < 2047))begin
            new_exp = norm_exp[10:0];
            normalized = norm_buf[50-:52];
        end
    end

    b_shift #(106) norm_final (   .in(norm_buf),
                                  .lr(1),
                                  .s(shift),
                                  .m(0),
                                  .out(z_or_subnorm));

    always_comb begin : GRS_OUTPUT
        grs_o[-1:-2] = norm_buf[-2:-3];
        grs_o[-3]    = |norm_buf [-4:-53];
    end
endmodule