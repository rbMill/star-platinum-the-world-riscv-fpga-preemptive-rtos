`timescale 1ns/100ps

module sint_divrem #(
    parameter MWIDTH = 32, 
    parameter GRS_WIDTH = 3,
    parameter MAX_ITER   = $clog2(MWIDTH+GRS_WIDTH) + 1
)(
    input  logic             clk,
    input  logic             rst_n,
    input  logic             valid_i,
    input  logic [  2 :   0] ctrl_i,
    input  logic [ -1 : -32] opa_i,
    input  logic [ -1 : -32] opb_i,
    input  logic             int_sign_i,
    output logic [  0 : -52] quo_o,
    output logic             valid_o
);

    localparam SWIDTH   = $clog2(MWIDTH+GRS_WIDTH);
    localparam FSMWIDTH = $clog2(MAX_ITER+3);

    // DIVSQRT STATE SIGNAL
    logic [FSMWIDTH - 1 : 0] state;

    // ITERATOR SIGNALS
    logic [0 : -(MWIDTH+GRS_WIDTH)] quo_iter;
    logic                           correction_done;
    logic                           int_iter_done;

    // EXPONENT CALCULATOR SIGNALS
    logic [12 : 0] interm_exp;
    logic [12 : 0] new_exp;
    logic [12 : 0] exp_calc_o;
    logic          IsNewExpNeg;

    // NORMALIZER SIGNALS
    logic [SWIDTH :                   0] num_lzc;
    logic [SWIDTH :                   0] den_lzc;  
    logic [     0 : -(MWIDTH+GRS_WIDTH)] numshifted;
    logic [     0 : -(MWIDTH+GRS_WIDTH)] denshifted;
    logic [    -1 :                  -3] norm_grs;
    logic                                denorm_done;

    // CONTROL CATEGORY SIGNALS
    logic isDiv;
    logic isRem;
    logic isInt;

    always_comb begin   : IS_DIV
        isDiv = ~(ctrl_i[2] && ctrl_i[0]);          // FP Division and Int Div/Rem
    end

    always_comb begin   : IS_REM
        isRem = !ctrl_i[2] && ctrl_i[0];
    end

    always_comb begin   : IS_INT
        isInt = ~ctrl_i[2];
    end

    /********************************************************************
                       START OF FINITE STATE MACHINE
    ********************************************************************/ 

    sint_divrem_state #(FSMWIDTH) fsm (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .iter_done_i(correction_done),
        .state_o(state),
        .valid_o(valid_o)
    );

    /********************************************************************
                        END OF FINITE STATE MACHINE
    ********************************************************************/ 


    /********************************************************************
                        START OF EXPONENT CALCULATOR
    ********************************************************************/ 

    sint_divrem_exp #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH), 
                  .SWIDTH(SWIDTH), .FSMWIDTH(FSMWIDTH)) exp_calc (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .iter_done_i(correction_done),
        .state_i(state),
        .opa_i(opa_i),
        .opb_i(opb_i),
        .num_lzc_i(num_lzc),
        .den_lzc_i(den_lzc),
        .interm_exp_o(interm_exp)
    );

    /********************************************************************
                         END OF EXPONENT CALCULATOR
    ********************************************************************/ 


    /********************************************************************
                            START OF NORMALIZER
    ********************************************************************/ 

    sint_divrem_norm #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH), .SWIDTH(SWIDTH)) normalizer (
        .iter_done_i(int_iter_done),
        .opa_i(opa_i),
        .opb_i(opb_i),
        .num_i(quo_iter),
        .interm_exp_i(interm_exp),
        .num_lzc_o(num_lzc),
        .den_lzc_o(den_lzc),
        .numshift_o(numshifted),
        .denshift_o(denshifted),
        .denorm_done_o(denorm_done)
    );

    /********************************************************************
                             END OF NORMALIZER
    ********************************************************************/ 


    /********************************************************************
                        START OF GOLDSCHMIDT ITERATOR
    ********************************************************************/ 

    sint_iterator #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) iterator (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .denorm_done_i(denorm_done),
        .ctrl_i(ctrl_i),
        .state_i(state),
        .opa_i(opa_i),
        .opb_i(opb_i),
        .numshift_i(numshifted),
        .denshift_i(denshifted),
        .isRem_i(isRem),
        .int_sign_i(int_sign_i),
        .quo_o(quo_iter),
        .int_iter_done_o(int_iter_done),
        .done_o(correction_done)
    );
    
    /********************************************************************
                         END OF GOLDSCHMIDT ITERATOR
    ********************************************************************/ 


    /********************************************************************
                            START OF OUTPUT LOGIC
    ********************************************************************/
    
    always_comb begin   : OUTPUT_QUOTIENT_MANTISSA
        quo_o = quo_iter;
    end

    /********************************************************************
                             END OF OUTPUT LOGIC
    ********************************************************************/

endmodule
