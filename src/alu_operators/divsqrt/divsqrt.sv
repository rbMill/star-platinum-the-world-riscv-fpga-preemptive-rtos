`timescale 1ns/100ps

module divsqrt #(
    parameter MWIDTH = 53, 
    parameter GRS_WIDTH = 6,
    parameter MAX_ITER   = $clog2(MWIDTH+GRS_WIDTH) + 1
)(
    input  logic             clk,
    input  logic             rst_n,
    input  logic             valid_i,
    input  logic [  2 :   0] ctrl_i,
    input  logic [ -1 : -53] opa_i,
    input  logic [ -1 : -53] opb_i,
    input  logic [ 12 :   0] expa_i,
    input  logic [ 12 :   0] expb_i,
    input  logic             isDouble_i,
    input  logic             int_sign_i,
    output logic [  0 : -52] quo_o,
    output logic [ 10 :   0] exp_o,
    output logic [ -1 :  -3] grs_o,
    output logic             valid_o
);

    localparam SWIDTH   = $clog2(MWIDTH+GRS_WIDTH);
    localparam FSMWIDTH = $clog2(MAX_ITER+3);

    logic [SWIDTH       :                   0] num_lzc;
    logic [SWIDTH       :                   0] den_lzc;  
    logic [FSMWIDTH - 1 :                   0] state;
    logic [0            : -(MWIDTH+GRS_WIDTH)] quo_iter_net;
    logic [0            : -(MWIDTH+GRS_WIDTH)] quo_iter;
    logic                                      correction_done_net;
    logic                                      correction_done;
    logic                                      int_iter_done_net;
    logic                                      int_iter_done;

    logic isDiv;
    always_comb begin   : IS_DIV
        isDiv = ~(ctrl_i[2] && ctrl_i[0]);
    end

    logic isRem;
    always_comb begin   : IS_REM
        isRem = !ctrl_i[2] && ctrl_i[0];
    end

    logic isInt;
    always_comb begin   : IS_INT
        isInt = ~ctrl_i[2];
    end

    /********************************************************************
                       START OF FINITE STATE MACHINE
    ********************************************************************/ 

    divsqrt_state #(FSMWIDTH) fsm (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .iter_done_i(correction_done),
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
        .iter_done_i(correction_done),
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
    
    logic [0 : -(MWIDTH+GRS_WIDTH)] numshifted;
    logic [0 : -(MWIDTH+GRS_WIDTH)] denshifted;
    logic [-1:                  -3] norm_grs;
    logic                           denorm_done;
    divsqrt_norm #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH), .SWIDTH(SWIDTH)) normalizer (
        .iter_done_i(correction_done || int_iter_done),
        .isInt_i(isInt),
        .ctrl_i(ctrl_i),
        .state_i(state),
        .opa_i(opa_i),
        .opb_i(opb_i),
        .num_i(quo_iter),
        .interm_exp_i(interm_exp),
        .new_exp_i(new_exp),
        .IsNewExpNeg_i(IsNewExpNeg),
        .num_lzc_o(num_lzc),
        .den_lzc_o(den_lzc),
        .numshift_o(numshifted),
        .denshift_o(denshifted),
        .grs_o(norm_grs),
        .denorm_done_o(denorm_done)
    );

    /********************************************************************
                             END OF NORMALIZER
    ********************************************************************/ 


    /********************************************************************
                        START OF GOLDSCHMIDT ITERATOR
    ********************************************************************/ 
    iterator #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) iterator (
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
        .int_sign_i(int_sign_i),
        .isInt_i(isInt),
        .isDiv_i(isDiv),
        .isRem_i(isRem),
        .isDouble_i(isDouble_i),
        .quo_o(quo_iter),
        .int_iter_done_o(int_iter_done),
        .done_o(correction_done)
    );
    
    // always_ff @( posedge clk or negedge rst_n ) begin : UNNORMALIZED_QUOTIENT
    //     if (!rst_n) begin
    //         quo_iter_reg <= 0;
    //     end
    //     else if (!valid_i) begin
    //         quo_iter_reg <= 0;
    //     end
    //     else if (correction_done_net || int_iter_done_net) begin
    //         quo_iter_reg <= quo_iter_net;
    //     end
    // end

    // always_ff @( posedge clk or negedge rst_n ) begin : ITERATION_AND_CORRECTION_DONE
    //     if (!rst_n) begin
    //         correction_done_reg <= 0;
    //         int_iter_done_reg   <= 0;
    //     end
    //     else if (!valid_i) begin
    //         correction_done_reg <= 0;
    //         int_iter_done_reg   <= 0;
    //     end
    //     else begin
    //         correction_done_reg <= correction_done_net;
    //         int_iter_done_reg   <= int_iter_done_net;
    //     end
    // end

    /********************************************************************
                         END OF GOLDSCHMIDT ITERATOR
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
        else if (ctrl_i == 4) begin
            quo_o = {numshifted[0:-23], 29'd0};
        end
        else if (ctrl_i == 6) begin
            quo_o = numshifted[0:-52];
        end
        else begin
            quo_o = quo_iter;
        end
    end

    always_comb begin   : OUTPUT_GRS
        grs_o = norm_grs;
    end

    /********************************************************************
                             END OF OUTPUT LOGIC
    ********************************************************************/

endmodule
