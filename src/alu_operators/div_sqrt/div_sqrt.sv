module div_sqrt (
    input   logic         clk,
    input   logic         rst_n,
    input   logic         valid_i,
    input   logic [52: 0] opa_i,
    input   logic [52: 0] opb_i,
    input   logic [ 2:0]  opmode_i,
    input   logic         int_sign_i,
    output  logic [52: 0] mant_o,
    output  logic [10: 0] exp_o,
    output  logic [-1:-3] grs_o,
    output  logic         valid_o
);
    
    logic [3:0] state;
    div_sqrt_state fsm (.clk(clk),
                        .rst_n(rst_n),
                        .valid_i(valid_i),
                        .opmode_i(opmode_i),
                        .state_o(state));

    

endmodule