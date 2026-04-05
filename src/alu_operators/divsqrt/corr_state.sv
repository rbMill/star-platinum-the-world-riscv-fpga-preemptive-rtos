module corr_state (
    input   logic       clk,
    input   logic       rst_n,
    input   logic       valid_i,
    input   logic       denorm_done_i,
    input   logic       iter_done_i,
    input   logic       isCorrectQuo_i,
    input   logic       isInt_i,
    output  logic [2:0] state_o,
    output  logic       busy_o,
    output  logic       done_o
);
    
    /*****************************************************************************
                                        STATE
                0 - IDLE
                1 - Normalize Integer (For int div/rem only)
                2 - Get Rem & RemP1
                3 - Get RemM1   OR   Get Int Result
                4 - Compare Correct Rem to Den << 54 or 25 AND 
                    Den << 55 or 26
    *****************************************************************************/

    logic [2:0] next_state;
    always_ff @( posedge clk or negedge rst_n ) begin : STATE_OUTPUT
        if (!rst_n) begin
            state_o <= 0;
        end
        else if (!valid_i) begin
            state_o <= 0;
        end
        else begin
            state_o <= next_state;
        end
    end

    always_comb begin : NEXT_STATE_LOGIC
        if (iter_done_i && state_o == 0 && isInt_i) begin
            next_state = 1;
        end
        if (state_o == 1 &&  denorm_done_i) begin
            next_state = 2;
        end
        if (state_o == 1 && !denorm_done_i) begin
            next_state = 1;
        end
        else if (iter_done_i && state_o == 0 && !isInt_i) begin
            next_state = 2;
        end
        else if ((~iter_done_i && state_o == 0) ||                      
                 (isInt_i && (state_o == 3))    || 
                 (state_o > 5)
                ) begin
            next_state = 0;
        end
        else if (state_o == 2 && isCorrectQuo_i && !isInt_i) begin
            next_state = 4;
        end
        else begin
            next_state = state_o + 1;
        end
    end

    always_comb begin : CORRECTION_DONE_SIGNAL
        done_o = ( (!isInt_i) && (state_o == 5)) || (state_o == 3 && isInt_i);
    end

    always_comb begin : CORRECTION_BUSY_SIGNAL
        busy_o = state_o != 0;
    end

endmodule