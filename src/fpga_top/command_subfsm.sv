`ifdef VERILATOR
    `include "src/fpga_top/fpga_typedef.sv"
    `include "src/fpga_top/timer.sv"
`endif

import fpga_typedef_pkg::*;
module command_subfsm #(
)(
    input   logic           rst,
    input   logic           local_rst,
    input   logic           clk,
    input   timer_flags_t   timer_flags_i,
    input   logic           check_busy,
    input   logic           hnibb_only,
    input   command_t       command,
    input   logic [7:0]     data_i,
    output  logic           lcd_rs,
    output  logic           lcd_rw,
    output  logic           lcd_en,
    inout   wire [3:0]      lcd_data,
    output  logic           command_done_o,
    output  logic           rst_done_o,
    output  logic           rst_timer_o
);

    typedef enum logic [3:0] { 
        CS0_WAIT_RESET,
        CS1_IDLE,
        CS2_STABILIZE_BUSY_COMMAND,
        CS3_ENH_BUSY_COMMAND,
        CS4_ENL_BUSY_COMMAND,
        CS5_IS_BUSY,
        CS6_STABILIZE_COMMAND_HNIBB,
        CS7_ENH_COMMAND_HNIBB,
        CS8_ENL_COMMAND_HNIBB,
        CS9_STABILIZE_COMMAND_LNIBB,
        CS10_ENH_COMMAND_LNIBB,
        CS11_ENL_COMMAND_LNIBB
    } command_state_t;


    command_state_t command_state;
    command_state_t next_command_state;

    // TIMER FLAGS RESET
    always_ff @( posedge clk or posedge rst ) begin
        if (rst)
            rst_timer_o <= 1;
        else
            rst_timer_o <= command_state != next_command_state;
    end

    // CURRENT STATE
    always_ff @( posedge clk or posedge rst ) begin : COMMAND_STATE
        if (rst) begin
            command_state <= CS0_WAIT_RESET;
        end
        else if (local_rst) begin
            command_state <= CS1_IDLE;
        end
        else begin
            command_state <= next_command_state;
        end
    end

    // NEXT STATE LOGIC
    always_comb begin : NEXT_STATE
        next_command_state = command_state;

        case (command_state)
            CS0_WAIT_RESET: begin
                if (timer_flags_i.reset)
                    next_command_state = CS1_IDLE;
                else if (timer_flags_i.reset && |command && check_busy)
                    next_command_state = CS2_STABILIZE_BUSY_COMMAND;
                else if (timer_flags_i.reset && |command && !check_busy)
                    next_command_state = CS6_STABILIZE_COMMAND_HNIBB;
            end
            CS1_IDLE: begin
                if (timer_flags_i.before_read_busy && |command && check_busy)
                    next_command_state = CS2_STABILIZE_BUSY_COMMAND;
                else if ( timer_flags_i.short_wait && |command && !check_busy)
                    next_command_state = CS6_STABILIZE_COMMAND_HNIBB;
            end  
            CS2_STABILIZE_BUSY_COMMAND: begin
                if (timer_flags_i.stabilize)
                    next_command_state = CS3_ENH_BUSY_COMMAND;
            end
            CS3_ENH_BUSY_COMMAND: begin
                if (timer_flags_i.high_enable)
                    next_command_state = CS4_ENL_BUSY_COMMAND;
            end
            CS4_ENL_BUSY_COMMAND: begin
                if (timer_flags_i.low_enable && lcd_data[3])
                    next_command_state = CS5_IS_BUSY;
                else if (timer_flags_i.low_enable && !lcd_data[3])
                    next_command_state = CS6_STABILIZE_COMMAND_HNIBB;
            end
            CS5_IS_BUSY: begin
                if (timer_flags_i.before_read_busy && lcd_data[3])
                    next_command_state = CS2_STABILIZE_BUSY_COMMAND;
                else if (timer_flags_i.before_read_busy && !lcd_data[3])
                    next_command_state = CS6_STABILIZE_COMMAND_HNIBB;
            end
            CS6_STABILIZE_COMMAND_HNIBB: begin
                if (timer_flags_i.stabilize)
                    next_command_state = CS7_ENH_COMMAND_HNIBB; 
            end
            CS7_ENH_COMMAND_HNIBB: begin
                if (timer_flags_i.high_enable)
                    next_command_state = CS8_ENL_COMMAND_HNIBB;
            end
            CS8_ENL_COMMAND_HNIBB: begin
                if (!hnibb_only) begin
                    if (timer_flags_i.low_enable)
                        next_command_state = CS9_STABILIZE_COMMAND_LNIBB;
                end
                else begin
                    if (timer_flags_i.before_read_busy && check_busy && |command)
                        next_command_state = CS2_STABILIZE_BUSY_COMMAND;
                    else if (timer_flags_i.long_wait && !check_busy &&  (command inside {CLEAR, RETURN_HOME}))
                        next_command_state = CS6_STABILIZE_COMMAND_HNIBB;
                    else if (timer_flags_i.short_wait && !check_busy && !(command inside {NO_COMMAND, CLEAR, RETURN_HOME}))
                        next_command_state = CS6_STABILIZE_COMMAND_HNIBB;
                    else if (timer_flags_i.short_wait)
                        next_command_state = CS1_IDLE;
                end
            end
            CS9_STABILIZE_COMMAND_LNIBB: begin
                if (timer_flags_i.stabilize)
                    next_command_state = CS10_ENH_COMMAND_LNIBB; 
            end
            CS10_ENH_COMMAND_LNIBB: begin
                if (timer_flags_i.high_enable)
                    next_command_state = CS11_ENL_COMMAND_LNIBB; 
            end
            CS11_ENL_COMMAND_LNIBB: begin
                if (timer_flags_i.before_read_busy && check_busy && |command)
                    next_command_state = CS2_STABILIZE_BUSY_COMMAND;
                else if (timer_flags_i.long_wait && !check_busy &&  (command inside {CLEAR, RETURN_HOME}))
                    next_command_state = CS6_STABILIZE_COMMAND_HNIBB;
                else if (timer_flags_i.short_wait && !check_busy && !(command inside {NO_COMMAND, CLEAR, RETURN_HOME}))
                    next_command_state = CS6_STABILIZE_COMMAND_HNIBB;
                else if (timer_flags_i.short_wait)
                    next_command_state = CS1_IDLE;
            end
            default: next_command_state = CS1_IDLE;
        endcase
    end

    // OUTPUT LOGIC FOR DONE SIGNALS
    always_comb begin : DONE_SIGNALS
        rst_done_o   = command_state != CS0_WAIT_RESET;

        case (command_state)
            CS8_ENL_COMMAND_HNIBB   : command_done_o =  hnibb_only && (next_command_state inside {CS1_IDLE, CS2_STABILIZE_BUSY_COMMAND, CS6_STABILIZE_COMMAND_HNIBB});
            CS11_ENL_COMMAND_LNIBB  : command_done_o = !hnibb_only && (next_command_state inside {CS1_IDLE, CS2_STABILIZE_BUSY_COMMAND, CS6_STABILIZE_COMMAND_HNIBB});
            default: command_done_o = 0;
        endcase
    end

    logic [3:0] lcd_data_buf;
    logic isHighZ;
    // OUTPUT LOGIC FOR LCD SIGNALS
    always_comb begin : OUTPUT
        case (command_state)
            CS0_WAIT_RESET: begin
                lcd_en          = 0;
                lcd_rs          = 0;
                lcd_rw          = 0;
                lcd_data_buf    = 0;
                isHighZ         = 0;
            end
            CS1_IDLE: begin
                lcd_en          = 0;
                lcd_rs          = 0;
                lcd_rw          = 0;
                lcd_data_buf    = 0;
                isHighZ         = 0;

            end
            CS2_STABILIZE_BUSY_COMMAND: begin   // MUST NOT OUTPUT LCD_DATA
                lcd_en          = 0;
                lcd_rs          = 0;
                lcd_rw          = 1;
                lcd_data_buf    = 0;
                isHighZ         = 1;
            end
            CS3_ENH_BUSY_COMMAND: begin         // MUST NOT OUTPUT LCD_DATA
                lcd_en          = 1;
                lcd_rs          = 0;
                lcd_rw          = 1;
                lcd_data_buf    = 0;
                isHighZ         = 1;
            end
            CS4_ENL_BUSY_COMMAND: begin         // MUST NOT OUTPUT LCD_DATA
                lcd_en          = 0;
                lcd_rs          = 0;
                lcd_rw          = 1;
                lcd_data_buf    = 0;
                isHighZ         = 1;
            end
            CS5_IS_BUSY: begin                  // MUST NOT OUTPUT LCD_DATA
                lcd_en          = 0;
                lcd_rs          = 0;
                lcd_rw          = 1;
                lcd_data_buf    = 0;
                isHighZ         = 1;
            end
            CS6_STABILIZE_COMMAND_HNIBB: begin
                lcd_en          = 0;
                CommandType(.isHighNibb(1), .command_i(command), .data_i(data_i),
                            .rs_o(lcd_rs), .rw_o(lcd_rw), .data_o(lcd_data_buf), .z_data_o(isHighZ));
            end
            CS7_ENH_COMMAND_HNIBB: begin
                lcd_en          = 1;
                CommandType(.isHighNibb(1), .command_i(command), .data_i(data_i),
                            .rs_o(lcd_rs), .rw_o(lcd_rw), .data_o(lcd_data_buf), .z_data_o(isHighZ));
            end
            CS8_ENL_COMMAND_HNIBB: begin
                lcd_en          = 0;
                CommandType(.isHighNibb(1), .command_i(command), .data_i(data_i),
                            .rs_o(lcd_rs), .rw_o(lcd_rw), .data_o(lcd_data_buf), .z_data_o(isHighZ));
            end
            CS9_STABILIZE_COMMAND_LNIBB: begin
                lcd_en          = 0;
                CommandType(.isHighNibb(0), .command_i(command), .data_i(data_i),
                            .rs_o(lcd_rs), .rw_o(lcd_rw), .data_o(lcd_data_buf), .z_data_o(isHighZ));
            end
            CS10_ENH_COMMAND_LNIBB: begin
                lcd_en          = 1;
                CommandType(.isHighNibb(0), .command_i(command), .data_i(data_i),
                            .rs_o(lcd_rs), .rw_o(lcd_rw), .data_o(lcd_data_buf), .z_data_o(isHighZ));
            end
            CS11_ENL_COMMAND_LNIBB: begin
                lcd_en          = 0;
                CommandType(.isHighNibb(0), .command_i(command), .data_i(data_i),
                            .rs_o(lcd_rs), .rw_o(lcd_rw), .data_o(lcd_data_buf), .z_data_o(isHighZ));
            end
            default: begin
                lcd_en          = 0;
                lcd_rs          = 0;
                lcd_rw          = 0;
                lcd_data_buf    = 0;
                isHighZ         = 1;
            end
        endcase
    end

    // DRIVER FOR LCD_DATA
    assign lcd_data = isHighZ ? 'bz : lcd_data_buf;

    task automatic CommandType( input   logic       isHighNibb, 
                                input   command_t   command_i, 
                                input   logic [7:0] data_i,
                                output  logic       rs_o,
                                output  logic       rw_o,
                                output  logic [3:0] data_o,
                                output  logic       z_data_o);
    begin
        if (isHighNibb) begin
            case (command_i)
                CLEAR, RETURN_HOME, ENTRY_MODE, DISPLAY_CONTROL: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = 4'b0000;
                    z_data_o = 0;
                end 
                FUNCTION_SET: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = {3'b001, data_i[4]};
                    z_data_o = 0;
                end
                CGRAM_ADDRESS: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = {2'b01, data_i[5:4]};
                    z_data_o = 0;
                end
                DDRAM_ADDRESS: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = {1'b1, data_i[6:4]};
                    z_data_o = 0;
                end
                READ_BUSY_AND_ADDRESS: begin        // MUST NOT OUTPUT LCD_DATA
                    rs_o = 0;
                    rw_o = 1;
                    data_o = 0;
                    z_data_o = 1;
                end
                WRITE_DATA: begin
                    rs_o = 0;
                    rw_o = 1;
                    data_o = data_i[7:4]; 
                    z_data_o = 0;
                end
                READ_DATA: begin                    // MUST NOT OUTPUT LCD_DATA
                    rs_o = 1;
                    rw_o = 1;
                    data_o = 0;
                    z_data_o = 1;
                end
                default: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = 0;
                    z_data_o = 1;
                end
            endcase
        end
        else begin
            case (command_i)
                CLEAR: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = 4'b0001;
                    z_data_o = 0;
                end 
                RETURN_HOME: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = 4'b0010;
                    z_data_o = 0;
                end 
                ENTRY_MODE: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = {2'b01, data_i[1:0]};
                    z_data_o = 0;
                end 
                DISPLAY_CONTROL: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = {1'b1, data_i[2:0]};
                    z_data_o = 0;
                end 
                FUNCTION_SET: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = {data_i[3:2], 2'b00};
                    z_data_o = 0;
                end
                CGRAM_ADDRESS, DDRAM_ADDRESS: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = data_i[3:0];
                    z_data_o = 0;
                end
                READ_BUSY_AND_ADDRESS: begin        // MUST NOT OUTPUT LCD_DATA
                    rs_o = 0;
                    rw_o = 1;
                    data_o = 0;
                    z_data_o = 1;
                end
                WRITE_DATA: begin
                    rs_o = 0;
                    rw_o = 1;
                    data_o = data_i[3:0]; 
                    z_data_o = 0;
                end
                READ_DATA: begin                    // MUST NOT OUTPUT LCD_DATA
                    rs_o = 1;
                    rw_o = 1;
                    data_o = 0;
                    z_data_o = 1;
                end
                default: begin
                    rs_o = 0;
                    rw_o = 0;
                    data_o = 0;
                    z_data_o = 1;
                end
            endcase
        end
    end
    endtask //automatic

endmodule
