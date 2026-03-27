`timescale 1ns/100ps

module divsqrt #(
    parameter MWIDTH = 53, 
    parameter GRS_WIDTH = 6,
    parameter MAX_ITER   = $clog2(MWIDTH+GRS_WIDTH) + 1
)(
    input  logic                    clk,
    input  logic                    rst_n,
    input  logic                    valid_i,
    input  logic [         2 :  0]  ctrl_i,
    input  logic [MWIDTH - 1 :  0]  opa_i,
    input  logic [MWIDTH - 1 :  0]  opb_i,
    input  logic [        12 :  0]  expa_i,
    input  logic [        12 :  0]  expb_i,
    input  logic                    int_sign_i,
    output logic [MWIDTH - 1 :  0]  quo_o,
    output logic [        31 :  0]  rem_o,
    output logic [        10 :  0]  exp_o,
    output logic [        -1 : -3]  grs_o,
    output logic                    valid_o
);

    localparam SWIDTH   = $clog2(MWIDTH+GRS_WIDTH);
    localparam FSMWIDTH = $clog2(MAX_ITER+3);

    logic [MWIDTH - 1   : -GRS_WIDTH] num_reg;
    logic [MWIDTH - 1   : -GRS_WIDTH] den_reg;
    logic [SWIDTH       :          0] num_lzc;
    logic [SWIDTH       :          0] den_lzc;  
    logic [FSMWIDTH - 1 :          0] state;
    logic                             iter_done;

    logic isDiv;
    always_comb begin   : IS_DIV
        isDiv = ~(ctrl_i[2] && ctrl_i[0]);
    end

    /********************************************************************
                       START OF FINITE STATE MACHINE
    ********************************************************************/ 

    divsqrt_state #(FSMWIDTH) fsm (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .iter_done_i(iter_done),
        .ctrl_i(ctrl_i),
        .state_o(state),
        .valid_o(valid_o)
    );

    /********************************************************************
                        END OF FINITE STATE MACHINE
    ********************************************************************/ 


    /********************************************************************
                        START OF EXPONENT CALCULATOR
    ********************************************************************/ 
    logic [12 : 0] interm_exp;
    logic [12 : 0] new_exp;
    logic [12 : 0] exp_calc_o;
    logic          IsNewExpNeg;
    divsqrt_exp #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH), 
                  .SWIDTH(SWIDTH), .FSMWIDTH(FSMWIDTH)) exp_calc (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .iter_done_i(iter_done),
        .ctrl_i(ctrl_i),
        .state_i(state),
        .expa_i(expa_i),
        .expb_i(expb_i),
        .opa_i(opa_i),
        .opb_i(opb_i),
        .num_lzc_i(num_lzc),
        .den_lzc_i(den_lzc),
        .interm_exp_o(interm_exp),
        .new_exp_o(new_exp),
        .exp_calc_o(exp_calc_o),
        .IsNewExpNeg_o(IsNewExpNeg)
    );

    /********************************************************************
                         END OF EXPONENT CALCULATOR
    ********************************************************************/ 


    /********************************************************************
                            START OF NORMALIZER
    ********************************************************************/ 
    
    logic [MWIDTH - 1 :   -GRS_WIDTH] numshifted;
    logic [MWIDTH - 1 :   -GRS_WIDTH] denshifted;
    divsqrt_norm #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH), .SWIDTH(SWIDTH)) normalizer (
        .iter_done_i(iter_done),
        .ctrl_i(ctrl_i),
        .state_i(state),
        .opa_i(opa_i),
        .opb_i(opb_i),
        .num_i(num_reg),
        .den_i(den_reg),
        .interm_exp_i(interm_exp),
        .new_exp_i(new_exp),
        .IsNewExpNeg_i(IsNewExpNeg),
        .num_lzc_o(num_lzc),
        .den_lzc_o(den_lzc),
        .numshift_o(numshifted),
        .denshift_o(denshifted)
    );

    /********************************************************************
                             END OF NORMALIZER
    ********************************************************************/ 


    /********************************************************************
                        START OF GOLDSCHMIDT ITERATOR
    ********************************************************************/ 
    logic [MWIDTH     :   -GRS_WIDTH] coeff;
    logic [2*MWIDTH-1 : -2*GRS_WIDTH] num_prod;
    logic [2*MWIDTH-1 : -2*GRS_WIDTH] den_prod;
    iterator #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) iterator (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .ctrl_i(ctrl_i),
        .state_i(state),
        .opa_i(opa_i),
        .opb_i(opb_i),
        .numshift_i(numshifted),
        .denshift_i(denshifted),
        .int_sign_i(int_sign_i),
        .isDiv_i(isDiv),
        .num_prod_o(num_prod),
        .den_prod_o(den_prod),
        .num_reg_o(num_reg),
        .den_reg_o(den_reg),
        .coeff_o(coeff),
        .iter_done_o(iter_done)
    );
    
    /********************************************************************
                         END OF GOLDSCHMIDT ITERATOR
    ********************************************************************/ 


    /********************************************************************
                          START OF STICKY BIT LOGIC
    ********************************************************************/ 

    logic sticky;
    always_ff @( posedge clk or negedge rst_n ) begin    : STICKY_BIT
        if (!rst_n) begin
            sticky <= 0;
        end
        else if (!valid_i) begin
            sticky <= 0;
        end
        else if (~iter_done && isDiv && ctrl_i[2:1] == 2'b11) begin
            sticky <= sticky || |num_prod[2*MWIDTH-2-(MWIDTH+GRS_WIDTH) : -2*GRS_WIDTH];
        end
        else if (~iter_done && isDiv && ctrl_i[2:1] == 2'b10) begin
            sticky <= sticky || |num_prod[2*MWIDTH-2-(MWIDTH+GRS_WIDTH) : -2*GRS_WIDTH];
        end
    end

    /********************************************************************
                           END OF STICKY BIT LOGIC
    ********************************************************************/ 


    /********************************************************************
                            START OF OUTPUT LOGIC
    ********************************************************************/
    always_comb begin   : OUTPUT_EXPONENT
        if (((exp_calc_o >= 2047) && ctrl_i == 6) ||
            ((exp_calc_o >=  255) && ctrl_i == 4)) begin
            exp_o = {11{1'b1}};
        end
        else begin
            exp_o = exp_calc_o;
        end
    end
    
    always_comb begin   : OUTPUT_QUOTIENT_MANTISSA
        if (((exp_calc_o >= 2047) && ctrl_i == 6) ||
            ((exp_calc_o >=  255) && ctrl_i == 4)) begin
            quo_o = 0;        
        end
        // else if (ctrl_i[2] && opa_i == opb_i) begin
        //     quo_o = {1'b1, (MWIDTH-1)'(0)};
        // end
        else if (ctrl_i == 4) begin
            quo_o = {numshifted[52 -: 24], 29'd0};
        end
        else if (ctrl_i == 6) begin
            quo_o = numshifted[52  :  0];
        end
        else if (interm_exp[12]) begin
            quo_o = 0;
        end
        else begin
            quo_o = coeff;
        end
    end

    always_comb begin   : OUTPUT_REMAINDER
        if (opb_i == 1 || opa_i == 0 || (opa_i == opb_i)) begin
            rem_o = 0;
        end
        else begin
            rem_o = coeff;
        end
    end

    always_comb begin   : OUTPUT_GRS
        if (numshifted == denshifted) begin
            grs_o        = 0;
        end 
        else if (&ctrl_i[2:1]) begin
            grs_o[-1:-2] =  numshifted[-1 :         -2];
            grs_o[   -3] = |numshifted[-3 : -GRS_WIDTH] || (IsNewExpNeg && |opa_i) || sticky;
        end
        else begin
            grs_o[-1:-2] =  numshifted[28 : 27];
            grs_o[   -3] = |numshifted[26 : 10] || (IsNewExpNeg && |opa_i) || sticky;
        end
    end

    /********************************************************************
                             END OF OUTPUT LOGIC
    ********************************************************************/

endmodule
