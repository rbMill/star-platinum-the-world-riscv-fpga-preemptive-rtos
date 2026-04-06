module  corr_ctrl #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic                             clk,
    input   logic                             rst_n,
    input   logic                             valid_i,
    input   logic                             isDouble_i,
    input   logic                             denorm_done_i,
    input   logic                             iter_done_i,
    input   logic                             isInt_i,
    input   logic                             isRem_i,
    input   logic                             int_sign_i,
    input   logic [2 :                     0] remLT_i,          // 0 : num, 1 : den, 2 : 3rd comparator
    input   logic [2 :                     0] remEQ_i,
    input   logic [31:                     0] intquo_i,            
    input   logic [31:                     0] unnorm_den_i,                
    input   logic [0 :   -(MWIDTH+GRS_WIDTH)] quo_i,            // Contains num_prod[0:-MWIDTH] of the last iteration
    input   logic [1 : -2*(MWIDTH+GRS_WIDTH)] rem_i,            
    output  logic [1 : -2*(MWIDTH+GRS_WIDTH)] rem_o,            
    output  logic [0 :   -(MWIDTH+GRS_WIDTH)] quo_o,
    output  logic [2 :                     0] mode_o,
    output  logic [1 :                    -1] whichQuo_o,       // 1: Quo + 1 ;  0: Quo ;   -1: Quo - 1
    output  logic                             busy_o,
    output  logic                             done_o            // Correction Done Signal
);


    // CORRECTION FSM SIGNALS
    logic [2:0] corr_state;
    logic       fsm_done;

    // QUOTIENT / REMAINDER REGISTERS
    logic [0 :             -(MWIDTH)] quo_reg;
    logic [1 : -2*(MWIDTH+GRS_WIDTH)] rem_reg;

    // REMAINDER COMPARISON REGISTERS
    logic [2 : 0] remLT2_reg;
    logic [2 : 0] remEQ2_reg;
    logic [2 : 0] remLT3_reg;
    logic [2 : 0] remEQ3_reg;

    // CORRECTOR SIGNALS
    logic [0 : -(MWIDTH)] correct_quo;

    // GRS SIGNAL
    logic [2 : 0] grs;
    logic [1 : 0] remLT_grs_encode;     // 0 : remLTden54_25   ;  1 : remLTden55_26
    logic [1 : 0] remEQ_grs_encode;     // 0 : remEQden54_25   ;  1 : remEQden55_26

    // EXACT QUOTIENT SIGNAL
    logic isExactQuo;

    // QUOTIENT BUFFER
    logic [0 : -(MWIDTH+GRS_WIDTH)] quo_buf;

    corr_state correction_fsm (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .iter_done_i(iter_done_i),
        .denorm_done_i(denorm_done_i),
        .isInt_i(isInt_i),
        .state_o(corr_state),
        .mode_o(mode_o),
        .busy_o(busy_o),
        .done_o(fsm_done)
    );

    always_ff @( posedge clk or negedge rst_n ) begin : QUOTIENT_REGISTER
        if (!rst_n) begin
            quo_reg <= 0;
        end
        else if (!valid_i) begin
            quo_reg <= 0;
        end
        else if (iter_done_i) begin
            quo_reg <= quo_i[0: -MWIDTH];           // Truncate when single ONLY during increment, decrement
        end
        else if (denorm_done_i) begin
            quo_reg <= intquo_i;
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin : REMAINDER_REGISTER
        if (!rst_n) begin
            rem_reg <= 0;
        end
        else if (!valid_i) begin
            rem_reg <= 0;
        end
        else if (mode_o == 2) begin
            rem_reg <= rem_i;           // Contains int_rem on LSBs
        end
    end

    assign rem_o = rem_reg;

    always_ff @( posedge clk or negedge rst_n ) begin : MODE2_COMPARISON_REG
        if (!rst_n) begin
            remLT2_reg <= 0;
            remEQ2_reg <= 0;
        end
        else if (!valid_i) begin
            remLT2_reg <= 0;
            remEQ2_reg <= 0;
        end
        else if (mode_o == 2) begin
            remLT2_reg <= remLT_i;
            remEQ2_reg <= remEQ_i;
        end
    end


    always_ff @( posedge clk or negedge rst_n ) begin : MODE3_COMPARISON_REG
        if (!rst_n) begin
            remLT3_reg <= 0;
            remEQ3_reg <= 0;
        end
        else if (!valid_i) begin
            remLT3_reg <= 0;
            remEQ3_reg <= 0;
        end
        else if (mode_o == 3) begin
            remLT3_reg <= remLT_i;
            remEQ3_reg <= remEQ_i;
        end
    end
 
    always_comb begin : WHICH_QUOTIENT_LOGIC
        whichQuo_o[ 1] = !remLT2_reg[1];
        whichQuo_o[ 0] = !remLT2_reg[0] && remLT2_reg[1];
        whichQuo_o[-1] =  remLT2_reg[0];
    end

    corrector #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) corrector (
        .isInt_i(isInt_i),
        .isDouble_i(isDouble_i),
        .isRem_i(isRem_i),
        .int_sign_i(int_sign_i),
        .quo_i(quo_reg),
        .rem_i(rem_reg),
        .unnorm_den_i(unnorm_den_i),
        .whichQuo_i(whichQuo_o),
        .quo_o(correct_quo)
    );


    always_comb begin : REM_LT
        remLT_grs_encode[0] = remLT3_reg[0];
        remLT_grs_encode[1] = remLT2_reg[0] ? remLT3_reg[1] : remLT3_reg[2];
    end

    always_comb begin : REM_EQ
        remEQ_grs_encode[0] = remEQ3_reg[0];
        remEQ_grs_encode[1] = remLT2_reg[0] ? remEQ3_reg[1] : remEQ3_reg[2];
    end

    always_comb begin : IS_EXACTQUO
        isExactQuo = |remEQ2_reg[1:0];
    end

    grs_encode encoder (
        .valid_grs_i(!isExactQuo),
        .remLT_i(remLT_grs_encode),
        .remEQ_i(remEQ_grs_encode),
        .grs_o(grs)
    );

    always_ff @( posedge clk or negedge rst_n ) begin : CORRECTION_DONE
        if (!rst_n) begin
            done_o <= 0;
        end
        else if (!valid_i) begin
            done_o <= 0;
        end 
        else begin
            done_o <= fsm_done;
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin : QUOTIENT_BUFFER_BEFORE_OUTPUT
        if (!rst_n) begin
            quo_buf <= 0;
        end
        else if (!valid_i) begin
            quo_buf <= 0;
        end 
        else if (isInt_i && fsm_done) begin
            quo_buf <= correct_quo;
        end
        else if (isInt_i && iter_done_i) begin
            quo_buf <= quo_i;
        end
        else if (isDouble_i) begin
            quo_buf <= {correct_quo, 3'd0};
        end
        else begin
            quo_buf <= {correct_quo[0:-24], 3'd0, 29'd0};
        end
    end

    always_comb begin : QUOTIENT_OUTPUT
        if (isInt_i) begin
            quo_o = quo_buf;
        end
        else if (isDouble_i) begin
            quo_o = {quo_buf[0:-MWIDTH], grs};
        end
        else begin
            quo_o = {quo_buf[0:-24], grs, 29'd0};
        end
    end

endmodule
