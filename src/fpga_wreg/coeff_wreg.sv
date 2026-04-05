module coeff_wreg #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic                             clk,
    input   logic                             isDouble_i,
    input   logic                             getP1_i,
    input   logic                             getM1_i,
    input   logic                             isDiv_i,
    input   logic [ 3 :                   0 ] state_i,
    input   logic [11 :                   0 ] approx_i,
    input   logic [ 0 : -(MWIDTH+GRS_WIDTH) ] den_reg_i,
    input   logic [ 0 : -(MWIDTH+GRS_WIDTH) ] quo_reg_i,
    output  logic [ 1 : -(MWIDTH+GRS_WIDTH) ] num_coeff_o,
    output  logic [ 1 : -(MWIDTH+GRS_WIDTH) ] den_coeff_o
);

    logic                             isDouble_reg;
    logic                             getP1_reg;
    logic                             getM1_reg;
    logic                             isDiv_reg;
    logic [ 3 :                   0 ] state_reg;
    logic [11 :                   0 ] approx_reg;
    logic [ 0 : -(MWIDTH+GRS_WIDTH) ] den_reg_reg;
    logic [ 0 : -(MWIDTH+GRS_WIDTH) ] quo_reg_reg;
    logic [ 1 : -(MWIDTH+GRS_WIDTH) ] num_coeff_net;
    logic [ 1 : -(MWIDTH+GRS_WIDTH) ] den_coeff_net;

    always_ff @( posedge clk ) begin
        isDouble_reg    <= isDouble_i;
        getP1_reg       <= getP1_i;
        getM1_reg       <= getM1_i;
        isDiv_reg       <= isDiv_i;
        state_reg       <= state_i;
        approx_reg      <= approx_i;
        den_reg_reg     <= den_reg_i;
        quo_reg_reg     <= quo_reg_i;
        num_coeff_o     <= num_coeff_net;
        den_coeff_o     <= den_coeff_net;
    end

    coeff #(.MWIDTH(MWIDTH), .GRS_WIDTH(GRS_WIDTH)) coeff (
        .isDouble_i(isDouble_reg),
        .getP1_i(getP1_reg),
        .getM1_i(getM1_reg),
        .isDiv_i(isDiv_reg),
        .state_i(state_reg),
        .approx_i(approx_reg),
        .den_reg_i(den_reg_reg),
        .quo_reg_i(quo_reg_reg),
        .num_coeff_o(num_coeff_net),
        .den_coeff_o(den_coeff_net)
    );

endmodule