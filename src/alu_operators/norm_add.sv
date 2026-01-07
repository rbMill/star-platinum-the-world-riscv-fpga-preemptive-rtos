`timescale 1ns/100ps

`ifdef VERILATOR
    `include "src/alu_operators/b_shift.sv"
    `include "src/alu_operators/leadzero.sv"
`endif 

/*

    Unnormalized Double Input must be : {Cin,1.M(52-Bit Mantissa),GRS}
    Unnormalized Single Input must be : {Cin,1.M(23-Bit Mantissa),GRS, 29'd0}

    Normalized Double Output must be  :  52-Bit Mantissa
    Normalized Single Output must be  : {23-Bit Mantissa, 29'd0}


*/

module norm_add #(
    localparam MWIDTH = 52,
    localparam EWIDTH = 11,
    localparam FULL_WIDTH = 57,     // 2-Bit Result of Hidden Bits (53rd bit of each operand) , Mantissa (52-bit Max) , GRS
    localparam SWIDTH = $clog2(55)
)(
    input  logic                    funct7_0,
    input  logic [FULL_WIDTH-1:0]   unnormalized,
    input  logic [    EWIDTH-1:0]   old_exp,
    output logic [    MWIDTH-1:0]   normalized,
    output logic [    EWIDTH-1:0]   new_exp,
    output logic [           2:0]   grs_o
);

    logic             lr;
    logic [SWIDTH:0]  zero_count;
    logic [SWIDTH:0]  shift_count;
    logic [    54:0]  prep_unnormalized;
    logic [    54:0]  bshift_out;

    leadzero #(55) lzc (   .in(prep_unnormalized),
                        .out(zero_count));

    b_shift #(55) bshift (  .in(prep_unnormalized),
                            .s (shift_count),
                            .lr(lr),
                            .m (0),
                            .out(bshift_out));

    // If there is a Carry, the input is right
    always_comb begin : SHIFT_DIRECTION
        lr = unnormalized[56];
    end

    always_comb begin : SINGLE_PRECISION_PREPROCESSING
        if (funct7_0) begin
            prep_unnormalized = unnormalized[55:1];
        end
        else begin
            prep_unnormalized = {unnormalized[55:30], 29'd0};
        end
    end

    always_comb begin : NUMBER_OF_SHIFTS
        // OVERFLOW
        if ((funct7_0 && &old_exp) || (!funct7_0 && (old_exp > EWIDTH'(254)))) begin
            shift_count = 0;
        end
        
        // WITH CIN
        else if (unnormalized[56]) begin
            if ((funct7_0 && (old_exp == EWIDTH'(2046))) || (!funct7_0 && (old_exp == EWIDTH'(254)))) begin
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

    always_comb begin   : NORMALIZED_AND_NEW_EXP_OUTPUTS

        // OVERFLOW
        if ((funct7_0 && &old_exp) || (!funct7_0 && (old_exp > EWIDTH'(254)))) begin
            normalized  = MWIDTH'(0);
            new_exp     = {EWIDTH{1'b1}};
        end
        
        // WITH CIN
        else if (unnormalized[56]) begin
            if ((funct7_0 && (old_exp == EWIDTH'(2046))) || (!funct7_0 && (old_exp == EWIDTH'(254)))) begin
                normalized  = MWIDTH'(0);
                new_exp     = {EWIDTH{1'b1}};
            end
            else begin
                normalized  = bshift_out[53 -: 52];
                new_exp     = old_exp + 1;
            end
        end

        // NO CIN
        else begin
            if (!zero_count[SWIDTH] && (old_exp > zero_count)) begin
                normalized  = bshift_out[53 -: 52];
                new_exp     = old_exp - zero_count;
            end
            else if (!zero_count[SWIDTH] && (old_exp <= zero_count)) begin
                normalized  = bshift_out[53 -: 52];
                new_exp     = 0;
            end
            else begin
                normalized  = MWIDTH'(0);
                new_exp     = EWIDTH'(0);    
            end
        end
    end                 : NORMALIZED_AND_NEW_EXP_OUTPUTS

    always_comb begin   : GRS_OUTPUT
        // OVERFLOW
        if ((funct7_0 && &old_exp) || (!funct7_0 && (old_exp > EWIDTH'(254)))) begin
            grs_o       = 3'd0;
        end
        
        // WITH CIN
        else if (unnormalized[56]) begin
            if ((funct7_0 && (old_exp == EWIDTH'(2046))) || (!funct7_0 && (old_exp == EWIDTH'(254)))) begin
                grs_o       = 3'd0;
            end
            else begin
                if (funct7_0) begin
                    grs_o[2:1]  = bshift_out[0 +: 2];               // Gets the Normalized Guard and Round Bits (Double)
                    grs_o[0]    = |unnormalized[1:0];               // If sticky bit is set, it stays, otherwise...
                                                                    // it gets the Unnormalized Round Bit (Double)
                end
                else begin
                    grs_o[2:1]  = bshift_out[30 -: 2];              // Gets the Normalized Guard and Round Bits (Single)
                    grs_o[0]    = |unnormalized[30 -: 2];           // If sticky bit is set, it stays, otherwise...
                                                                    // it gets the Unnormalized Round Bit (Double)
                end
            end
        end

        // NO CIN
        else begin
            if (!zero_count[SWIDTH] && (old_exp > zero_count)) begin
                if (funct7_0) begin
                    grs_o[2:1]  = bshift_out[0 +: 2];               // Gets the Normalized Guard and Round Bits (Double)
                    grs_o[0]    = unnormalized[0];                  // Gets the Unnormalized Sticky Bit (Double)
                end
                else begin
                    grs_o[2:1]  = bshift_out[30 -: 2];              // Gets the Normalized Guard and Round Bits (Single)
                    grs_o[0]    = unnormalized[29];                 // Gets the Unnormalized Sticky Bit (Single)
                end
            end
            else if (!zero_count[SWIDTH] && (old_exp <= zero_count)) begin
                if (funct7_0) begin
                    grs_o[2:1]  = bshift_out[0 +: 2];               // Gets the Normalized Guard and Round Bits (Double)
                    grs_o[0]    = unnormalized[0];                  // Gets the Unnormalized Sticky Bit (Double)
                end
                else begin
                    grs_o[2:1]  = bshift_out[30 -: 2];              // Gets the Normalized Guard and Round Bits (Single)
                    grs_o[0]    = unnormalized[29];                 // Gets the Unnormalized Sticky Bit (Single)
                end
            end
            else begin
                grs_o[2:1]  = 2'd0;
                if (funct7_0) begin
                    grs_o[0]    = unnormalized[0];                  // Gets the Unnormalized Sticky Bit (Double)
                end
                else begin
                    grs_o[0]    = unnormalized[29];                 // Gets the Unnormalized Sticky Bit (Single)
                end            
            end
        end
    end                 : GRS_OUTPUT

endmodule