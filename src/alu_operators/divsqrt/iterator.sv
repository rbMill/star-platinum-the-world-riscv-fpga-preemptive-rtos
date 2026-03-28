module iterator #(
    parameter MWIDTH = 53, 
    parameter GRS_WIDTH = 6
)(
    input   logic                             clk,
    input   logic                             rst_n,
    input   logic                             valid_i,
    input   logic [         2 :            0] ctrl_i,
    input   logic [         3:             0] state_i,
    input   logic [MWIDTH - 1 :            0] opa_i,
    input   logic [MWIDTH - 1 :            0] opb_i,
    input   logic [MWIDTH - 1 :   -GRS_WIDTH] numshift_i,
    input   logic [MWIDTH - 1 :   -GRS_WIDTH] denshift_i,
    input   logic                             isDiv_i,
    input   logic                             int_sign_i,
    output  logic [2*MWIDTH-1 : -2*GRS_WIDTH] num_prod_o,
    output  logic [2*MWIDTH-1 : -2*GRS_WIDTH] den_prod_o,
    output  logic [MWIDTH - 1 :   -GRS_WIDTH] num_reg_o,
    output  logic [MWIDTH - 1 :   -GRS_WIDTH] den_reg_o,
    output  logic [MWIDTH     :   -GRS_WIDTH] coeff_o,
    output  logic                             iter_done_o
);

    /********************************************************************
                       START OF INITIAL APPROXIMATION
    ********************************************************************/

    logic [11:0] approx;
    divsqrt_lut lut (   .index_i(denshift_i[MWIDTH-3 -: 8]),
                        .isDiv_i(isDiv_i),
                        .approx_o(approx));

    logic [11:0] lut_approx;
    always_ff @( posedge clk or negedge rst_n ) begin    : LUT_APPROX_REG
        if (!rst_n) begin
            lut_approx <= 0;
        end
        else if (!valid_i) begin
            lut_approx <= 0;
        end
        else begin
            lut_approx <= approx;
        end
    end

    /********************************************************************
                        END OF INITIAL APPROXIMATION
    ********************************************************************/


    /********************************************************************
                       START OF GOLDSCHMIDT ITERATOR
    ********************************************************************/

    logic [MWIDTH : -GRS_WIDTH] coeff_calc_ai;
    logic [MWIDTH : -GRS_WIDTH] coeff_calc_bi;
    addsub #(1 + MWIDTH + GRS_WIDTH) coeff_calc (
        .opa_i(coeff_calc_ai),
        .opb_i(coeff_calc_bi),
        .mode_i(1),
        .out(coeff_o)
    );

    always_comb begin   : COEFFICIENT_ADDSUB
        if (state_i == 1) begin                                                           // Use Initial Approximation to get No and Do
            coeff_calc_ai = {lut_approx, (MWIDTH+GRS_WIDTH+1-12)'(0)};
            coeff_calc_bi = 0;
        end
        else if (state_i == 5 && ctrl_i == 0 &&  int_sign_i) begin
            coeff_calc_ai = 0;
            coeff_calc_bi = num_reg_o;
        end
        else if (state_i == 5 && ctrl_i == 0 && !int_sign_i) begin
            coeff_calc_ai = num_reg_o;
            coeff_calc_bi = 0;
        end
        else if (state_i == 5 && ~ctrl_i[2]) begin
            coeff_calc_ai = num_reg_o;
            coeff_calc_bi = 0;
        end
        else if (state_i == 6 && ((ctrl_i == 1 && !int_sign_i) || (ctrl_i == 3))) begin
            coeff_calc_ai = opa_i;
            coeff_calc_bi = num_reg_o;
        end
        else if (state_i == 6 && (ctrl_i == 1) &&  int_sign_i) begin
            coeff_calc_ai = num_reg_o;
            coeff_calc_bi = opa_i;
        end
        else begin                                                    // 
            coeff_calc_ai = {1'b1, (MWIDTH+GRS_WIDTH)'(0)};
            coeff_calc_bi = den_reg_o;
        end
    end

    logic [MWIDTH     :   -GRS_WIDTH] num_fact_b;
    always_comb begin   : OPB_NUMERATOR_MULTIPLIER
        if (state_i == 5 && (ctrl_i == 1 || ctrl_i == 3)) begin
            num_fact_b = opb_i;
        end
        else begin
            num_fact_b = num_reg_o;
        end
    end

    // NUMERATOR MULTIPLIER
    dadda78 num_mul (.opa_i(coeff_o), .opb_i(num_fact_b), .prod_o(num_prod_o));

    // DENOMINATOR MULTIPLIER
    dadda78 den_mul (.opa_i(coeff_o), .opb_i(den_reg_o), .prod_o(den_prod_o));

    /********************************************************************
                        END OF GOLDSCHMIDT ITERATOR
    ********************************************************************/


    /********************************************************************
                       START OF NUM AND DEN REGISTERS
    ********************************************************************/

    logic iter_done;
    always_ff @( posedge clk or negedge rst_n ) begin    : NUMERATOR_REGISTER
        if (!rst_n) begin
            num_reg_o <= 0;
        end
        else if (!valid_i) begin
            num_reg_o <= 0;
        end
        else if ( state_i >= 1 && (numshift_i == denshift_i) ) begin
            num_reg_o <= {1'b1, (MWIDTH+GRS_WIDTH-1)'(0)};
        end
        else if ( ctrl_i[2] && (state_i == 0)) begin
            num_reg_o <= numshift_i;
        end
        else if (!ctrl_i[2] && (state_i == 0 || state_i == 4)) begin
            num_reg_o <= numshift_i;
        end
        else if (state_i == 5 && (ctrl_i == 1 || ctrl_i == 3)) begin
            num_reg_o <= num_prod_o;
        end
        else if (state_i > 0 &&  ctrl_i[2]) begin
            num_reg_o <=  num_prod_o[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH] + ((( num_prod_o[2*MWIDTH-2-(MWIDTH+GRS_WIDTH)   ] &&  |num_prod_o[2*MWIDTH-2-(MWIDTH+GRS_WIDTH+1):-2*GRS_WIDTH]) || 
                                                                         (&num_prod_o[2*MWIDTH-2-(MWIDTH+GRS_WIDTH)-:2] && ~|num_prod_o[2*MWIDTH-2-(MWIDTH+GRS_WIDTH+2):-2*GRS_WIDTH])) 
                            && iter_done);
        end
        else if (state_i > 0 && ~ctrl_i[2]) begin
            num_reg_o <=  {num_prod_o[2*MWIDTH-2 -: 33], (MWIDTH+GRS_WIDTH-33)'(0)} + {num_prod_o[2*MWIDTH-2-33], (MWIDTH+GRS_WIDTH-33)'(0)};
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin    : DENOMINATOR_REGISTER
        if (!rst_n) begin
            den_reg_o <= 0;
        end
        else if (!valid_i) begin
            den_reg_o <= 0;
        end
        else if (state_i >= 1 && (numshift_i == denshift_i)) begin
            den_reg_o <= {1'b1, (MWIDTH+GRS_WIDTH-1)'(0)};
        end
        else if (state_i == 3 && ~ctrl_i[2]) begin
            den_reg_o <= {1'b1, (MWIDTH+GRS_WIDTH-1)'(0)};
        end
        else if (state_i == 0) begin
            den_reg_o <= denshift_i;
        end
        else if (state_i > 0 && ctrl_i[2]) begin
            den_reg_o <=  den_prod_o[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH] + (den_prod_o[2*MWIDTH-2-(MWIDTH+GRS_WIDTH)] && iter_done);
        end
        else if (state_i > 0 && ~ctrl_i[2]) begin
            den_reg_o <=  {den_prod_o[2*MWIDTH-2 -: 33], (MWIDTH+GRS_WIDTH-33)'(0)} + {den_prod_o[2*MWIDTH-2-33], (MWIDTH+GRS_WIDTH-33)'(0)};
        end
    end

    always_comb begin
        iter_done = (  den_prod_o[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH] == {1'b0, {(MWIDTH+GRS_WIDTH-1){1'b1}}} ) || 
                    (( den_prod_o[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH] == {1'b1, (MWIDTH+GRS_WIDTH-1)'(0)}) && state_i == 4);
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            iter_done_o <= 0;
        end
        else if (!valid_i || iter_done_o) begin
            iter_done_o <= 0;
        end
        else if (state_i > 3) begin
            iter_done_o <= iter_done || (state_i == 10);
            // iter_done_o <= ( den_prod_o[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH] == {1'b1, (MWIDTH+GRS_WIDTH-1)'(0)} );
            // iter_done_o <= ( den_prod_o[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH] == {1'b0, {(MWIDTH+GRS_WIDTH-1){1'b1}}} ) || 
            //                ( den_prod_o[2*MWIDTH-2 -: MWIDTH+GRS_WIDTH] == {1'b1, (MWIDTH+GRS_WIDTH-1)'(0)} );
        end
        else begin
            iter_done_o <= 0;
        end
    end

    /********************************************************************
                        END OF NUM AND DEN REGISTERS
    ********************************************************************/
    
endmodule