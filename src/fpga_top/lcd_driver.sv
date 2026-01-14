
/****************************************
Operating Frequency 270kHz

RS R/W
 0   0  - Write Instructions
 0   1  - Read Busy Flag (DB7) and address counter (DB0-DB6)
 1   0  - Write Data into the Data Register
 1   1  - Read Data from the Data Register

Busy Flag (BF)
When BF = "High”, it indicates that the internal operation is being processed. So during this time the next
instruction cannot be accepted. BF can be read, when RS = Low and R/W = High (Read Instruction Operation),
through DB7 port. Before executing the next instruction, be sure that BF is not High. Before checking BF, be
sure to wait at least 80us. Please refer to Page 27 for the example. Do NOT keep “E” always “High” for
checking BF.

N F 
1 X - 2-Line 5x8 Character

DDRAM Address (Stores the character codes)
    Line 1 - 0x00 to 0x0F
    Line 2 - 0x40 to 0x4F
    *NOTE: Every write to the ddram, the address increments/decrements automatically by 1

START OF INITIALIZATION BY INSTRUCTION

0th Step    - Power On

1st Step    - Wait > 40 ms, after Vcc reaches to 4.5 V 
            - During this 40 ms wait state happens the initialization  by reset

2nd Step    - Function Set 1 (Sets to 8-bit Mode ??)
            - {RS, R/W, Data[7:4]} = 0_0_0011
            - Wait > 37 us

3rd Step    - Function Set 2 (Sets to 4-bit Mode ??)
            - {RS, R/W, Data[7:4]} = 0_0_0010
            - Wait 1 Cycle
            - {RS, R/W, Data[7:4]} = 0_0_NFXX (or 0_0_1000 -> 2-Line 5x8 Character Display)
            - Wait > 37 us

4th Step    - Function Set 3 (Sets to 4-bit Mode Again ??)
            - {RS, R/W, Data[7:4]} = 0_0_0010
            - Wait 1 Cycle
            - {RS, R/W, Data[7:4]} = 0_0_NFXX (or 0_0_1000 -> 2-Line 5x8 Character Display)
            - Wait > 37 us

**Can insert Read Busy starting here**

5th Step    - Display On/Off Control
            - {RS, R/W, Data[7:4]} = 0_0_0000
            - Wait 1 Cycle
            - {RS, R/W, Data[7:4]} = 0_0_1DCB (or 0_0_1100 -> Turns on the Display)
            - Wait > 37 us
            
6th Step    - Display Clear
            - {RS, R/W, Data[7:4]} = 0_0_0000
            - Wait 1 Cycle
            - {RS, R/W, Data[7:4]} = 0_0_0001
            - Wait > 1.52 ms

7th Step    - Entry Mode Set
            - {RS, R/W, Data[7:4]} = 0_0_0000
            - Wait 1 Cycle
            - {RS, R/W, Data[7:4]} = 0_0_01_I/D_S (0_0_0110 -> LeftToRight Writing with no Display Shift)
            - Wait > 37 us

END OF INITIALIZATION BY INSTRUCTION

START OF OPERATION

8th Step    - Check Busy Flag 


Next Steps will be triggered only by display_now signal

9th Step    - If not busy, set ddram address to 0x00 using return home
            - If busy, wait another delay until busy deasserts and then set the ddram address to 0x00

10th Step   - Write into the ddram by setting the writing mode and providing the data into the data port

...

Nth Step   - After the 16th Write, set the ddram address to 0x40

N+1 Step   - Write 16 times

N+N Step   - Return Home


COUNTER

    short_wait_time = 75us              - Commands that are not Display Clear or Return Home (> 37 us)
    long_wait_time = 3.5 ms             - For Display Clear and Return Home commands (>1.52 ms)
    stabilization_time = 2 us
    reset_time = 100 ms                 - Waiting time after powering on (> 40 ms)
    before_read_busy_time = 160 us      - Waiting time before reading the busy flag (> 80 us)
    high_enable_time = 2 us             - Time to maintain the HIGH state of Enable (not specified in datasheet but google says > 450ns)
    low_enable_time = 2 us             - Time to maintain the HIGH state of Enable (not specified in datasheet but google says > 450ns)

****************************************/

`ifdef VERILATOR
    `include "src/fpga_top/fpga_typedef.sv"
    `include "src/fpga_top/command_subfsm.sv"
    `include "src/fpga_top/lcd_init.sv"
    `include "src/fpga_top/lcd_formatter.sv"
    `include "src/fpga_top/timer.sv"
`endif

import fpga_typedef_pkg::*;
module lcd_driver
(
    input   logic         rst,
    input   logic         clk,
    input   logic [63:0]  line1,
    input   logic [15:0]  hex_char1,
    input   logic [63:0]  line2,
    input   logic [15:0]  hex_char2,
    input   logic         refresh_disp,
    output  logic         lcd_rs,
    output  logic         lcd_rw,
    output  logic         lcd_en,
    inout   wire  [ 3:0]  lcd_data
);
    
    // LCD DRIVER STATE VARIABLES
    main_state_t main_state;
    main_state_t next_main_state;

    // LCD INITIALIZER SIGNALS
    logic       init_command_done_i;
    logic       init_rst_done_i;
    command_t   init_command_o;
    logic       init_check_busy_o;
    logic       init_hnibb_only_o;
    logic [7:0] init_data_o;
    logic       init_rst_command_subfsm_o;
    logic       init_done_o;

    // LCD FORMATTER SUBFSM SIGNALS
    logic [63:0] form_string_i;
    logic [15:0] form_hex_char_i;
    logic        form_isLine1;
    logic        form_command_done_i;
    command_t    form_command_o;
    logic [7:0]  form_data_o;
    logic        form_rst_command_subfsm_o;
    logic        form_format_done_o;

    // COMMAND SUBFSM SIGNALS
    logic           com_rst;
    logic           com_check_busy_i;
    logic           com_hnibb_only_i;
    command_t       com_command_i;
    logic [7:0]     com_data_i;
    logic           com_command_done_o;
    logic           com_rst_done_o;
    logic           com_rst_timer_o;

    // TIMER SIGNALS
    timer_flags_t   timer_flags;

    // CURRENT MAIN STATE
    always_ff @( posedge clk or posedge rst ) begin : CURRENT_MAIN_STATE
        if (rst) begin
            main_state <= MS0_INITIALIZE;
        end
        else begin
            main_state <= next_main_state;
        end
    end                                             : CURRENT_MAIN_STATE

    // NEXT MAIN STATE
    always_comb begin   : NEXT_MAIN_STATE

        next_main_state = main_state;

        case (main_state)
            MS0_INITIALIZE: begin
                if (init_done_o && refresh_disp)
                    next_main_state = MS1_DISPLAY_LINE1;
            end
            MS1_DISPLAY_LINE1: begin
                if (form_format_done_o)
                    next_main_state = MS2_DISPLAY_LINE2;
            end
            MS2_DISPLAY_LINE2: begin
                if (form_format_done_o && refresh_disp)
                    next_main_state = MS1_DISPLAY_LINE1;
                else if (form_format_done_o && !refresh_disp)
                    next_main_state = MS0_INITIALIZE;
            end
            default: next_main_state = MS0_INITIALIZE;
        endcase
    end                 : NEXT_MAIN_STATE

    lcd_init initializer (  .rst, .clk,
                            .command_done_i(init_command_done_i),
                            .rst_done_i(init_rst_done_i),
                            .timer_flags_i(timer_flags),
                            .command_o(init_command_o),
                            .check_busy_o(init_check_busy_o),
                            .hnibb_only_o(init_hnibb_only_o),
                            .data_o(init_data_o),
                            .rst_command_subfsm_o(init_rst_command_subfsm_o),
                            .init_done_o);

    lcd_formatter format (  .rst(rst || refresh_disp), 
                            .clk,
                            .timer_flags_i(timer_flags),
                            .string_i(form_string_i),
                            .hex_char_i(form_hex_char_i),
                            .isLine1_i(form_isLine1),
                            .command_done_i(form_command_done_i),
                            .command_o(form_command_o),
                            .data_o(form_data_o),
                            .rst_command_subfsm_o(form_rst_command_subfsm_o),
                            .format_done_o(form_format_done_o));

    timer timer (.clk, .rst(rst || com_rst_timer_o), .timer_flags_o(timer_flags));

    // LCD FORMATTER ISLINE1, STRING, & HEX_CHAR IN DIFFERENT MAIN STATES 
    always_comb begin
        if (main_state == MS2_DISPLAY_LINE2) begin
            form_string_i   = line2; 
            form_hex_char_i = hex_char2;
            form_isLine1    = 0;
        end
        else begin
            form_string_i   = line1; 
            form_hex_char_i = hex_char1;
            form_isLine1    = 1;
        end
    end

    // COMMAND SUBFSM SIGNALS IN DIFFERENT MAIN STATES
    always_comb begin
        case (main_state)
            MS1_DISPLAY_LINE1, MS2_DISPLAY_LINE2: begin
                com_rst              = form_rst_command_subfsm_o;
                com_check_busy_i     = 0;
                com_hnibb_only_i     = 0;
                com_command_i        = form_command_o;
                com_data_i           = form_data_o;
            end
            default : begin
                com_rst              = init_rst_command_subfsm_o;
                com_check_busy_i     = init_check_busy_o;
                com_hnibb_only_i     = init_hnibb_only_o;
                com_command_i        = init_command_o;
                com_data_i           = init_data_o;
            end
        endcase
    end

    always_comb begin
        case (main_state)
            MS1_DISPLAY_LINE1, MS2_DISPLAY_LINE2: begin
                form_command_done_i  = com_command_done_o;
                init_command_done_i  = 0;
                init_rst_done_i      = 1;
            end
            default : begin
                form_command_done_i  = 0;
                init_command_done_i  = com_command_done_o;
                init_rst_done_i      = com_rst_done_o;
            end
        endcase
    end

    // LCD OUTPUT LOGIC
    command_subfsm sub (.rst(rst), 
                        .local_rst(com_rst),
                        .clk,
                        .timer_flags_i(timer_flags),
                        .check_busy(com_check_busy_i), 
                        .hnibb_only(com_hnibb_only_i),
                        .command(com_command_i),
                        .data_i(com_data_i),
                        .lcd_rs,
                        .lcd_rw,
                        .lcd_en,
                        .lcd_data,
                        .command_done_o(com_command_done_o),
                        .rst_done_o(com_rst_done_o),
                        .rst_timer_o(com_rst_timer_o));

endmodule
