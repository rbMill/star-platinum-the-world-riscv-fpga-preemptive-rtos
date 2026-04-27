import sdram_typedefs::*;

module sdram_state (
    input   logic               clock,
    input   logic               reset_n,
    input   logic               count_zero,
    input   logic               row_match,
    input   logic               write_en,
    input   logic               read_en,
    input   logic               refresh_required,
    input   logic               r_valid,
    // input   logic               write_ready,
    output  sdram_state_t       state,
    output  sdram_state_t       next_state
);


    always_comb begin : next_state_update
        if (count_zero)
            case (state)
                INIT_DELAY      : next_state = INIT_PRECHARGE;
                INIT_PRECHARGE  : next_state = INIT_AUTO;
                INIT_AUTO       : next_state = INIT_WAIT;
                INIT_WAIT       : next_state = CONFIG_MODE;
                CONFIG_MODE     : next_state = SDRAM_IDLE;

                SDRAM_IDLE      : begin
                    if (refresh_required)
                        next_state = REFRESH;
                    else if (r_valid)
                        next_state = SDRAM_IDLE;
                    else if (write_en | read_en)
                        next_state = ACTIVE;
                    else
                        next_state = SDRAM_IDLE;
                end

                ACTIVE          : begin
                    if (write_en)
                        next_state = WRITE;  
                    else
                        next_state = READ_CMD;
                end

                READ_CMD        : next_state = SDRAM_READ_DATA;
                SDRAM_READ_DATA : next_state = PRECHARGE;
                WRITE           : next_state = (write_en & row_match & ~refresh_required) ? WRITE : ACTIVE_WAIT;
                // WRITE_2         : next_state = PRECHARGE;
                ACTIVE_WAIT     : next_state = PRECHARGE;
                PRECHARGE       : next_state = SDRAM_IDLE;
                REFRESH         : next_state = SDRAM_IDLE;

                default         : next_state = SDRAM_IDLE;
            endcase
        else
            next_state = state;
    end


    always_ff @( posedge clock ) begin : state_update
        if (~reset_n)
            state <= INIT_DELAY;
        else
            state <= next_state;
    end
    

endmodule