module corr_state (
    input   logic       clk,
    input   logic       rst_n,
    input   logic       valid_i,
    input   logic       denorm_done_i,
    input   logic       iter_done_i,
    input   logic       isInt_i,
    output  logic [2:0] state_o,
    output  logic [2:0] mode_o,
    output  logic       busy_o,
    output  logic       done_o
);
    
    /*****************************************************************************
                                        STATE
                0 - IDLE / ITERATION STAGE
                1 - Normalize Integer (For int div/rem only)
                2 - Quotient Decider (Mode 1)
                3 - Quotient Corrector / Sign Corrector (DONE)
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

    always_comb begin : MODE_OUTPUT
        mode_o = state_o;
    end

    always_comb begin : CORRECTION_DONE_SIGNAL
        done_o = state_o == 3;
    end

    always_comb begin : CORRECTION_BUSY_SIGNAL
        busy_o = state_o != 0;
    end

endmodule
