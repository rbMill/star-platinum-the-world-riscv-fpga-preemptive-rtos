module corr_state (
    input   logic       clk,
    input   logic       rst_n,
    input   logic       valid_i,
    input   logic       isDiv_i,
    input   logic       denorm_done_i,
    input   logic       iter_done_i,
    input   logic       sqrt_iter_done_i,
    input   logic       isInt_i,
    input   logic [1:0] sqrtLT_i,
    input   logic [1:0] sqrtEQ_i,
    output  logic [2:0] state_o,
    output  logic       busy_o,
    output  logic       done_o
);
    
    /*****************************************************************************
                                        STATE
        DIVISION
            0 - IDLE / ITERATION STAGE
            1 - Normalize Integer (For int div/rem only)
            2 - Quotient Decider
            3 - Quotient Corrector / Sign Corrector (DONE)
        
        SQUARE ROOT
            0 - IDLE / ITERATION STAGE
            1 - Square Root Corrector for -53 (Correct Sqrt is + 0 or + 1)
            2 - Square Root Corrector for -53 (Correct Sqrt is - 1) (Skippable)
            3 - Square Root Corrector for -54
            4 - Square Root Corrector for -55
            5 - Square Root Corrector for -56 (DONE)
    *****************************************************************************/

    logic [2:0] next_state;
    always_ff @( posedge clk ) begin : STATE_OUTPUT
        if (!rst_n || !valid_i) begin
            state_o <= 0;
        end
        else begin
            state_o <= next_state;
        end
    end

    always_comb begin : NEXT_STATE_LOGIC
        if (isDiv_i) begin
            if ((iter_done_i && state_o == 0 && isInt_i)) begin
                next_state = 1;
            end
            else if (iter_done_i && state_o == 0 && !isInt_i) begin
                next_state = 2;
            end
            else if (state_o == 1) begin
                next_state = state_o + denorm_done_i;
            end
            else if (state_o == 2) begin
                next_state = 3;
            end
            else begin
                next_state = 0;
            end
        end
        else begin
            if (sqrt_iter_done_i) begin
                next_state = 1;
            end
            else if (state_o == 1 && &sqrtLT_i) begin
                next_state = 2;
            end
            else if (state_o == 1 && (~&sqrtLT_i)) begin
                next_state = 3;
            end
            // else if (state_o == 1 && (~&sqrtLT_i || |sqrtEQ_i)) begin
            //     next_state = 3;
            // end
            else if (state_o >= 2 && state_o < 6) begin
                next_state = state_o + 1;
            end
            else begin
                next_state = 0;
            end
        end
    end

    always_comb begin : CORRECTION_DONE_SIGNAL
        if (isDiv_i) begin
            done_o = state_o == 3;
        end
        else begin
            done_o = state_o == 5;
        end
    end

    always_comb begin : CORRECTION_BUSY_SIGNAL
        busy_o = state_o != 0;
    end

endmodule
