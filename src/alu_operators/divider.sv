`timescale 1ns/100ps

module divider #(parameter DWIDTH = 32, parameter FRAC_WIDTH = 32) (
    input  logic                  clk,
    input  logic [DWIDTH - 1 : 0] num,
    input  logic [DWIDTH - 1 : 0] den,
    output logic [DWIDTH - 1 : 0] q
);
    localparam FSM_WIDTH = $clog2($clog2(DWIDTH));  
    localparam MAX_ITER = $clog2(DWIDTH);

    // Shift Length
    logic [DWIDTH - 1 : 0] slen = 0;
    logic                  norm_done = 0;

    logic [DWIDTH+FRAC_WIDTH - 1 : 0] norm_num;
    logic [DWIDTH+FRAC_WIDTH - 1 : 0] norm_den;

endmodule
