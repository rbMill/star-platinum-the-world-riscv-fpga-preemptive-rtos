`ifdef VERILATOR
    `include "src/alu_operators/b_shift.sv"
    `include "src/alu_operators/addsub.sv"
    `include "src/alu_operators/magcomp.sv"
`endif 

    /*
    
        Input: DOUBLE
        manta_i = mant_doubleA
        mantb_i = mant_doubleB
        expa_i  = exp_doubleA
        expb_i  = exp_doubleB

        Input: SINGLE
        manta_i = {mant_singleA, 29'd0}
        mantb_i = {mant_singleB, 29'd0}
        expa_i  = {3'd0, exp_singleA}
        expb_i  = {3'd0, exp_singleB}

    */

module fma_align (
    input   logic            clk,
    input   logic            rst_n,
    input   logic            valid_i,
    input   logic            isDouble_i,
    input   logic            isInt_i,
    input   logic [ 1: -104] manta_i,
    input   logic [ 0: -52 ] mantb_i,
    input   logic [12:    0] expa_i, 
    input   logic [10:    0] expb_i, 
    output  logic [ 0: -107] manta_o,                     // Hidden, Mantissa, GRS
    output  logic [ 0: -107] mantb_o,                     // Hidden, Mantissa, GRS
    output  logic [11:    0] exp_o,
    output  logic            valid_o,
    output  logic            stall_o
);

    logic state;
    always_ff @( posedge clk or negedge rst_n ) begin
        if(!rst_n) begin
            state <= 0;
        end
        else if (!valid_i) begin
            state <= 0;
        end
        else if (isInt_i) begin
            state <= 0;
        end
        else if (!isInt_i) begin
            state <= ~state;
        end
    end

    /********************************************************************
                        START OF INPUT PREPROCESSING
    ********************************************************************/
    logic [0: -107] prep_manta;
    logic           hbita;
    always_comb begin
        if (manta_i[1]) begin
            prep_manta = {manta_i[1:-104], 2'd0};
        end
        else begin
            prep_manta = {manta_i[0:-104], 3'd0};
        end
    end

    logic [0: -107] prep_mantb;
    logic           hbitb;
    always_comb begin
        hbitb       = |expb_i;
        prep_mantb  = isDouble_i ? {hbitb, mantb_i, 55'd0} : {hbitb, mantb_i[-1 -: 23], 84'd0};
    end
    /********************************************************************
                         END OF INPUT PREPROCESSING
    ********************************************************************/


    /********************************************************************
                     START OF EFFECTIVE EXPONENT CALCULATION
    ********************************************************************/    
    logic [12:0] eff_expa;
    always_comb begin
        eff_expa = (expa_i == 0 && |manta_i) ? 1 : (expa_i + manta_i[1]); 
    end

    logic [10:0] eff_expb;
    always_comb begin
        eff_expb = (expb_i == 0 && |mantb_i) ? 1 : expb_i; 
    end
    /********************************************************************
                      END OF EFFECTIVE EXPONENT CALCULATION
    ********************************************************************/    

    /********************************************************************
                        START OF NEW EXPONENT CALCULATION
    ********************************************************************/    

    logic altb;
    magcomp #(12) exp_comp (.opa_i(eff_expa),
                            .opb_i(eff_expb),
                            .lt_o(altb));

    logic final_altb;
    always_comb begin
        final_altb = eff_expa[12] || (!eff_expa[12] && altb);
    end

    logic [12:0] addsub_a;
    logic [12:0] addsub_b;
    logic [12:0] addsub_o;
    logic [11:0] exp_diff;
    always_comb begin
        if (~state) begin
            if (final_altb) begin
                addsub_a    = eff_expb;
                addsub_b    = eff_expa;
            end
            else begin
                addsub_a    = eff_expa;
                addsub_b    = eff_expb;
            end
        end
        else begin
            if (isDouble_i) begin
                addsub_a    = 107;          // X.XXXXXXXXX...XXXX_GR    (Double)
                addsub_b    = exp_diff;
            end
            else begin
                addsub_a    = 49;           // X.XXXXXXXXX...XXXX_GR    (Single)
                addsub_b    = exp_diff;
            end
        end
    end

    addsub #(13) addsub (.opa_i(addsub_a),
                         .opb_i(addsub_b),
                         .mode_i(1),
                         .out(addsub_o));

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            exp_diff <= 0;
        end
        else if (!valid_i) begin
            exp_diff <= 0;
        end
        else if (!state) begin
            exp_diff <= addsub_o;
        end
    end

    /********************************************************************
                         END OF NEW EXPONENT CALCULATION
    ********************************************************************/    


    /********************************************************************
                            START OF BARREL SHIFTER
    ********************************************************************/    
    logic [ 0: -107] bshift_i;
    logic [ 6:    0] bshift_count;
    logic [ 0: -107] bshift_o;

    logic exp_diff_gteq_mantcount;
    always_comb begin
        if (~state) begin
            exp_diff_gteq_mantcount = isDouble_i ? (addsub_o >= 107) : (addsub_o >= 49);
        end
        else begin
            exp_diff_gteq_mantcount = isDouble_i ? (exp_diff >= 107) : (exp_diff >= 49);
        end
    end

    always_comb begin
        bshift_i = (final_altb) ? prep_manta : prep_mantb;
    end

    always_comb begin
        if (~state) begin
            bshift_count = exp_diff_gteq_mantcount ? 127  : addsub_o;
        end
        else begin
            bshift_count = exp_diff_gteq_mantcount ? 0    : addsub_o;
        end
    end

    b_shift #(108) bshift ( .in(bshift_i),
                            .s(bshift_count),
                            .lr(~state),
                            .m(0),
                            .out(bshift_o));

    logic [ 0: -107] aligned_mant_buf;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            aligned_mant_buf <= 0;
        end
        else if (!valid_i) begin
            aligned_mant_buf <= 0;
        end
        else if (!state) begin
            aligned_mant_buf <= bshift_o;
        end
    end

    /********************************************************************
                             END OF BARREL SHIFTER
    ********************************************************************/    


    /********************************************************************
                        START OF MANTISSA AND GRS OUTPUT
    ********************************************************************/    

    always_comb begin

        // case ({isInt_i, isDouble_i, final_altb})
        //     3'b100, 3'b101, 3'b110, 3'b111: begin
        //         manta_o = manta_i;
        //         mantb_o = mantb_i;
        //     end 
        //     3'b011: begin
        //         manta_o[  0  : -106] = aligned_mant_buf[0:-106];
        //         manta_o[       -107] = |bshift_o;
        //         mantb_o[  0  : -106] = prep_mantb[0:-106];
        //         mantb_o[       -107] = 0;
        //     end
        //     3'b010: begin
        //         manta_o[  0  : -106] = prep_manta[0:-106];
        //         manta_o[       -107] = 0;
        //         mantb_o[  0  : -106] = aligned_mant_buf[0:-106];
        //         mantb_o[       -107] = |bshift_o;
        //     end
        //     3'b001: begin
        //         manta_o[  0 -:   49] = aligned_mant_buf[0-: 49];
        //         manta_o[        -49] = |bshift_o;
        //         mantb_o[  0 -:   49] = prep_mantb[0-: 49];
        //         mantb_o[        -49] = 0;
        //     end
        //     3'b000: begin
        //         manta_o[  0 -:   49] = prep_manta[0-: 49];
        //         manta_o[        -49] = 0;
        //         mantb_o[  0 -:   49] = aligned_mant_buf[0-: 49];
        //         mantb_o[        -49] = |bshift_o;
        //         manta_o[-50  : -107] = 0;
        //         mantb_o[-50  : -107] = 0;
        //     end
        // endcase

        if (isInt_i) begin
            manta_o              = manta_i;
            mantb_o              = mantb_i;
        end
        else if (isDouble_i && final_altb) begin
            manta_o[  0  : -106] = aligned_mant_buf[0:-106];
            manta_o[       -107] = |bshift_o;
            mantb_o[  0  : -106] = prep_mantb[0:-106];
            mantb_o[       -107] = 0;
        end
        else if ( isDouble_i && ~final_altb) begin
            manta_o[  0  : -106] = prep_manta[0:-106];
            manta_o[       -107] = 0;
            mantb_o[  0  : -106] = aligned_mant_buf[0:-106];
            mantb_o[       -107] = |bshift_o;
        end
        else if (~isDouble_i && final_altb) begin
            manta_o[  0 -:   49] = aligned_mant_buf[0-: 49];
            manta_o[        -49] = |bshift_o;
            mantb_o[  0 -:   49] = prep_mantb[0-: 49];
            mantb_o[        -49] = 0;
            manta_o[-50  : -107] = 0;
            mantb_o[-50  : -107] = 0;
        end
        else begin
            manta_o[  0 -:   49] = prep_manta[0-: 49];
            manta_o[        -49] = 0;
            mantb_o[  0 -:   49] = aligned_mant_buf[0-: 49];
            mantb_o[        -49] = |bshift_o;
            manta_o[-50  : -107] = 0;
            mantb_o[-50  : -107] = 0;
        end
    end

    /********************************************************************
                         END OF MANTISSA AND GRS OUTPUT
    ********************************************************************/    

    always_comb begin
        exp_o = final_altb ? expb_i : eff_expa;
    end

    always_comb begin
        valid_o = valid_i && (isInt_i ? state == 0 : state == 1);
    end

    always_comb begin
        stall_o = valid_i && !isInt_i && state == 0;
    end

endmodule