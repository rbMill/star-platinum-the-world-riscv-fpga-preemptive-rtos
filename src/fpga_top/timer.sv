`ifdef VERILATOR
    `include "src/fpga_top/fpga_typedef.sv"
`endif

import fpga_typedef_pkg::*;
module timer #(
    parameter FREQ = 250,                   // In KHz 
    parameter SHORT_WAIT_TIME = 0.075,      // In ms
    parameter LONG_WAIT_TIME  = 3.5,        // In ms
    parameter STABILIZATION_TIME = 0.002,   // In ms
    parameter RESET_TIME = 100,             // In ms
    parameter BEFORE_READ_BUSY_TIME = 0.16, // In ms
    parameter HIGH_ENABLE_TIME = 0.002,     // In ms
    parameter LOW_ENABLE_TIME = 0.002,      // In ms
    localparam int SHORT_WAIT_COUNT         = FREQ * SHORT_WAIT_TIME,
    localparam int LONG_WAIT_COUNT          = FREQ * LONG_WAIT_TIME,
    localparam int STABILIZATION_COUNT      = FREQ * STABILIZATION_TIME,
    localparam int RESET_COUNT              = FREQ * RESET_TIME,
    localparam int BEFORE_READ_BUSY_COUNT   = FREQ * BEFORE_READ_BUSY_TIME,
    localparam int HIGH_ENABLE_COUNT        = FREQ * HIGH_ENABLE_TIME,
    localparam int LOW_ENABLE_COUNT         = FREQ * LOW_ENABLE_TIME
)
(
    input   logic clk,
    input   logic rst,
    output  timer_flags_t timer_flags_o
);

    // COUNTER
    logic [31:0] count;
    always_ff @( posedge clk or posedge rst) begin
        if (rst)
            count <= 0;
        else
            count <= count + 1;
    end

    // FLAG ASSERTION
    always_ff @( posedge clk or posedge rst ) begin
        if (rst)
            timer_flags_o <= 0;
        else begin
            if (count == SHORT_WAIT_COUNT)
                timer_flags_o.short_wait <= 1;
            if (count == LONG_WAIT_COUNT)
                timer_flags_o.long_wait <= 1;
            if (count == STABILIZATION_COUNT)
                timer_flags_o.stabilize <= 1;
            if (count == RESET_COUNT)
                timer_flags_o.reset <= 1;
            if (count == BEFORE_READ_BUSY_COUNT)
                timer_flags_o.before_read_busy <= 1;
            if (count == HIGH_ENABLE_COUNT)
                timer_flags_o.high_enable <= 1;
            if (count == LOW_ENABLE_COUNT)
                timer_flags_o.low_enable <= 1;
        end
    end
endmodule
