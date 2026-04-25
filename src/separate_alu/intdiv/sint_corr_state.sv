module sint_corr_state (
    input   logic       clk,
    input   logic       rst_n,
    input   logic       valid_i,
    input   logic       denorm_done_i,
    input   logic       iter_done_i,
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
        if ((iter_done_i && state_o == 0)) begin
            next_state = 1;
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

    always_comb begin : CORRECTION_DONE_SIGNAL
        done_o = state_o == 3;
    end

    always_comb begin : CORRECTION_BUSY_SIGNAL
        busy_o = state_o != 0;
    end

endmodule
