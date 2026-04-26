module  sint_corr_ctrl #(
    parameter MWIDTH = 32,
    parameter GRS_WIDTH = 3
)(
    input   logic                             clk,
    input   logic                             rst_n,
    input   logic                             valid_i,
    input   logic                             denorm_done_i,
    input   logic                             iter_done_i,  
    input   logic                             isRem_i,
    input   logic                             int_sign_i,
    input   logic [2 :                     0] remLT_i,          // 0 : num, 1 : den, 2 : 3rd comparator
    input   logic [2 :                     0] remEQ_i,
    input   logic [31:                     0] intquo_i,            
    input   logic [31:                     0] unnorm_den_i,                
    input   logic [0 :   -(MWIDTH+GRS_WIDTH)] quo_i,            // Contains num_prod[0:-(MWIDTH+GRS_WIDTH)] of the last iteration
    input   logic [1 : -2*(MWIDTH+GRS_WIDTH)] rem_i,            
    output  logic [1 : -2*(MWIDTH+GRS_WIDTH)] rem_o,            
    output  logic [0 :   -(MWIDTH+GRS_WIDTH)] quo_o,
    output  logic [2 :                     0] mode_o,
    output  logic [1 :                    -1] whichQuo_o,       // 1: Quo + 1 ;  0: Quo ;   -1: Quo - 1
    output  logic [2 :                     0] corr_state_o,     
    output  logic                             busy_o,
    output  logic                             done_o            // Correction Done Signal
);

    // CORRECTION FSM SIGNALS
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

    // QUOTIENT BUFFER
    logic [0 : -(MWIDTH+GRS_WIDTH)] quo_buf;

    sint_corr_state correction_fsm (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .denorm_done_i(denorm_done_i),
        .iter_done_i(iter_done_i),
        .state_o(corr_state_o),
        .busy_o(busy_o),
        .done_o(fsm_done)
    );

    always_ff @( posedge clk ) begin : QUOTIENT_REGISTER
        if (!rst_n || !valid_i) begin
            quo_reg <= 0;
        end
        else if (denorm_done_i) begin
            quo_reg <= intquo_i;
        end
    end

    always_ff @( posedge clk ) begin : REMAINDER_REGISTER
        if (!rst_n || !valid_i) begin
            rem_reg <= 0;
        end
        else if ( mode_o == 2 ) begin
            rem_reg <= rem_i;               // Contains int_rem on LSBs 
        end
    end

    always_ff @( posedge clk ) begin : MODE2_COMPARISON_REG
        if (!rst_n || !valid_i) begin
            remLT2_reg <= 0;
            remEQ2_reg <= 0;
        end
        else if (mode_o == 2) begin
            remLT2_reg <= remLT_i;
            remEQ2_reg <= remEQ_i;
        end
    end

    always_ff @( posedge clk ) begin : MODE3_COMPARISON_REG
        if (!rst_n || !valid_i) begin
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

    sint_corrector #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) corrector (
        .isRem_i(isRem_i),
        .int_sign_i(int_sign_i),
        .quo_i(quo_reg),
        .rem_i(rem_reg),
        .unnorm_den_i(unnorm_den_i),
        .whichQuo_i(whichQuo_o),
        .quo_o(correct_quo)
    );

    always_ff @( posedge clk ) begin : CORRECTION_DONE
        if (!rst_n || !valid_i) begin
            done_o <= 0;
        end
        else begin
            done_o <= fsm_done;
        end
    end

    always_ff @( posedge clk ) begin : QUOTIENT_BUFFER_BEFORE_OUTPUT
        if (!rst_n || !valid_i) begin
            quo_buf <= 0;
        end
        else if (fsm_done) begin
            quo_buf <= correct_quo;
        end
        else if (iter_done_i) begin
            quo_buf <= quo_i;
        end
    end

    always_comb begin : QUOTIENT_OUTPUT
        quo_o = quo_buf;
    end

    always_comb begin : MODE_OUTPUT
        mode_o = corr_state_o;
    end

    always_comb begin : REM_OUTPUT
        rem_o = rem_reg;
    end

endmodule
