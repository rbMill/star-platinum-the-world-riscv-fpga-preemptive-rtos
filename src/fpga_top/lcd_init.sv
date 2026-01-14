`ifdef VERILATOR
    `include "src/fpga_top/fpga_typedef.sv"
`endif

import fpga_typedef_pkg::*;
module lcd_init (
    input   logic           rst,
    input   logic           clk,
    input   logic           command_done_i,
    input   logic           rst_done_i,
    input   timer_flags_t   timer_flags_i,
    output  command_t       command_o,
    output  logic           check_busy_o,
    output  logic           hnibb_only_o,
    output  logic [7:0]     data_o,
    output  logic           rst_command_subfsm_o,
    output  logic           init_done_o
);
    
    init_state_t    init_state;
    init_state_t    next_init_state;

    always_ff @( posedge clk or posedge rst ) begin : INITIALIZATION_STATE
        if (rst)
            init_state <= IS0_INIT_RESET;
        else
            init_state <= next_init_state;
    end

    // NEXT INITIALIZATION STATE
    always_comb begin

        next_init_state = init_state;

        case (init_state)
            IS0_INIT_RESET: begin
                if (rst_done_i)
                    next_init_state = IS1_FUNCSET1;
            end
            IS7_INIT_DONE: begin
                next_init_state = IS7_INIT_DONE;
            end
            default: begin
                if (command_done_i)
                    next_init_state = init_state_t'(int'(init_state) + 1);
            end
        endcase
    end

    // COMMAND SUBFSM CONTROL OUTPUT LOGIC
    always_comb begin
        case (init_state)
            IS0_INIT_RESET: begin                       // Waits > 40ms after powering on
                check_busy_o    = 0;
                hnibb_only_o    = 0;
                command_o       = NO_COMMAND;
                data_o          = 0;
            end 
            IS1_FUNCSET1: begin                         // Sets the lcd to 8-bit mode
                check_busy_o    = 0;
                hnibb_only_o    = 1;
                command_o       = FUNCTION_SET;
                data_o          = 8'b0011_0000;
            end
            IS2_FUNCSET2: begin                         // Sets the lcd to 4-bit mode with 2 lines
                check_busy_o    = 0;
                hnibb_only_o    = 0;
                command_o       = FUNCTION_SET;
                data_o          = 8'b0010_1000;
            end
            IS3_FUNCSET3: begin                         // Sets the lcd again to 4-bit mode with 2 lines
                check_busy_o    = 0;
                hnibb_only_o    = 0;
                command_o       = FUNCTION_SET;
                data_o          = 8'b0010_1000;
            end
            IS4_DISPLAY_CONTROL: begin                  // Turns on the lcd display
                check_busy_o    = 0;
                hnibb_only_o    = 0;
                command_o       = DISPLAY_CONTROL;
                data_o          = 8'b0000_1100;
            end
            IS5_DISPLAY_CLEAR: begin                    // Clears the display
                check_busy_o    = 0;
                hnibb_only_o    = 0;
                command_o       = CLEAR;
                data_o          = 0;
            end
            IS6_ENTRY_MODE: begin                       // Sets the writing direction to left-right w/o display shift
                check_busy_o    = 0;
                hnibb_only_o    = 0;
                command_o       = ENTRY_MODE;
                data_o          = 8'b0000_0110;
            end
            IS7_INIT_DONE: begin                        // Sets the command
                check_busy_o    = 0;
                hnibb_only_o    = 0;
                command_o       = NO_COMMAND;
                data_o          = 0;
            end
        endcase
    end

    // DONE OUTPUT LOGIC
    always_comb begin
        init_done_o = init_state == IS7_INIT_DONE;
    end

    // RESET COMMAND SUBFSM OUTPUT LOGIC
    always_comb begin 
        rst_command_subfsm_o = (timer_flags_i.low_enable && init_state != next_init_state);
    end

endmodule
