module  corrector #(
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
    input   logic                             numEQden_i,
    input   logic [2 :                     0] remLT_i,          // 0 : num, 1 : den, 2 : 3rd comparator
    input   logic [2 :                     0] remEQ_i,
    input   logic [31:                     0] intquo_i,            
    input   logic [31:                     0] intquoP1_i,            
    input   logic [0 :             -(MWIDTH)] quo_i,            // Contains num_prod[0:-MWIDTH] of the last iteration
    input   logic [0 :             -(MWIDTH)] quoP1_M1_i,       // Contains quoP1 (state 2) or quoM1 (state 3)
    input   logic [1 : -2*(MWIDTH+GRS_WIDTH)] rem_i,            // Also contains the int quo
    input   logic [1 : -2*(MWIDTH+GRS_WIDTH)] remP1_M1_i,
    output  logic [1 : -2*(MWIDTH+GRS_WIDTH)] rem_o,
    output  logic [0 :   -(MWIDTH+GRS_WIDTH)] quo_o,
    output  logic [2 :                     0] mode_o,
    output  logic                             getP1_o,
    output  logic                             getM1_o,
    output  logic                             isIntM1_o,
    output  logic                             busy_o,
    output  logic                             done_o            // Correction Done Signal
);

    logic isCorrectQuo;
    logic [2:0] grs;

    logic [2:0] corr_state;
    corr_state correction_fsm (
        .clk(clk),
        .rst_n(rst_n),
        .valid_i(valid_i),
        .iter_done_i(iter_done_i),
        .denorm_done_i(denorm_done_i),
        .isCorrectQuo_i(isCorrectQuo),
        .isInt_i(isInt_i),
        .state_o(corr_state),
        .busy_o(busy_o),
        .done_o(done_o)
    );

    always_comb begin : IS_CORRECT_QUO
        isCorrectQuo = ( ~(remLT_i[1] && remLT_i[0]) && (corr_state == 2)) || (corr_state == 3);
    end

    logic [0 : -(MWIDTH+GRS_WIDTH)] quo_reg;
    always_ff @( posedge clk or negedge rst_n ) begin : QUOTIENT_REG
        if (!rst_n) begin
            quo_reg <= 0;
        end
        else if (!valid_i) begin
            quo_reg <= 0;
        end
        else if (denorm_done_i) begin
            quo_reg <= intquo_i;
        end
        else if (((corr_state == 2) && !remLT_i[1]) && isInt_i) begin
            quo_reg <= intquoP1_i;
        end
        else if ((corr_state == 3) && isInt_i) begin
            quo_reg <= rem_i;
        end
        // else if (numEQden_i && !isInt_i) begin
        //     quo_reg <= {2'd1, (MWIDTH+GRS_WIDTH)'(0)};
        // end
        else if (iter_done_i) begin
            quo_reg <= {quo_i[0 : -24], ({29{isDouble_i || isInt_i}} & quo_i[-25 : -53]), (GRS_WIDTH)'(0)};
        end
        else if (((corr_state == 2) && !remLT_i[1]) || (corr_state == 3) && !isInt_i) begin
            quo_reg <= {quoP1_M1_i, (GRS_WIDTH)'(0)};
        end
        else if ((corr_state == 4) &&  isDouble_i) begin
            quo_reg <= {quo_reg[0:-MWIDTH], grs};
        end
        else if ((corr_state == 4) && ~isDouble_i) begin
            quo_reg <= {quo_reg[0:-24], grs, 29'd0};
        end
    end

    always_ff @( posedge clk or negedge rst_n ) begin : REMAINDER_REG
        if (!rst_n) begin
            rem_o <= 0;
        end
        else if (!valid_i) begin
            rem_o <= 0;
        end 
        else if ((corr_state == 3) && isInt_i) begin
            rem_o <= remP1_M1_i;
        end
        else if (((corr_state == 2) && !remLT_i[1]) || (corr_state == 3)) begin      // Use the Den
            rem_o <= remP1_M1_i;
        end
        else if (corr_state == 2) begin
            rem_o <= rem_i;
        end
        else if (corr_state == 4 && !remLT_i[0]) begin
            rem_o <= rem_i;
        end
    end

    logic isExactQuo;
    always_ff @( posedge clk or negedge rst_n ) begin : IS_EXACTQUO_REG
        if (!rst_n) begin
            isExactQuo <= 0;
        end
        else if (!valid_i) begin
            isExactQuo <= 0;
        end 
        else if (corr_state == 2) begin         // Indicates that thew Quotient is Exact with no Remainder, thus grs is invalid
            isExactQuo <= |remEQ_i[1:0];
        end
    end

    logic [1 : 0] remLT_grs_encode;     // 0 : remLTden54_25   ;  1 : remLTden55_26
    always_comb begin : REM_LT
        remLT_grs_encode[0] = remLT_i[0];
        remLT_grs_encode[1] = remLT_i[0] ? remLT_i[1] : remLT_i[2];
    end

    logic [1 : 0] remEQ_grs_encode;     // 0 : remEQden54_25   ;  1 : remEQden55_26
    always_comb begin : REM_EQ
        remEQ_grs_encode[0] = remEQ_i[0];
        remEQ_grs_encode[1] = remLT_i[0] ? remEQ_i[1] : remEQ_i[2];
    end

    grs_encode encoder (
        .valid_grs_i(corr_state == 4 && !numEQden_i && !isExactQuo),
        .remLT_i(remLT_grs_encode),
        .remEQ_i(remEQ_grs_encode),
        .grs_o(grs)
    );

    always_comb begin : QUOTIENT_OUTPUT
        quo_o = quo_reg;
    end

    always_comb begin : MODE_OUTPUT
        case (corr_state)
            0, 1: mode_o = 0; 
            2   : mode_o = 1; 
            3   : mode_o = isInt_i ? 3 : 1;
            4   : mode_o = 2;
            default: mode_o = 0;
        endcase
    end

    always_comb begin : GETP1_M1_OUTPUT
        getP1_o = corr_state == 2;
        getM1_o = corr_state == 3;
    end

    always_ff @( posedge clk or negedge rst_n ) begin : IS_INT_CORRECT_OUTPUT
        if (!rst_n) begin
            isIntM1_o <= 0;
        end
        else if (!valid_i) begin
            isIntM1_o <= 0;
        end
        else begin
            isIntM1_o <= (remLT_i[1] && remLT_i[0]) && (corr_state == 2);
        end
    end

endmodule
