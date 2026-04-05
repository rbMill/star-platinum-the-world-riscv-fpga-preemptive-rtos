module mod_dadda58_wreg #(
    parameter MWIDTH = 53,
    parameter GRS_WIDTH = 3
)(
    input   logic                             clk,
    input   logic                             isDouble_i,
    input   logic                             int_sign_i,
    input   logic [ 1:                     0] mode_i,
    input   logic [ 1:   -(MWIDTH+GRS_WIDTH)] mul_ai,
    input   logic [ 1:   -(MWIDTH+GRS_WIDTH)] mul_bi,
    input   logic [ 0:   -(MWIDTH+GRS_WIDTH)] num_i,
    input   logic [ 3: -2*(MWIDTH+GRS_WIDTH)] den_sub_i,
    input   logic [ 0: -2*(MWIDTH+GRS_WIDTH)] rem_i,
    output  logic [ 0: -2*(MWIDTH+GRS_WIDTH)] out_o,
    output  logic                             lt_o,
    output  logic                             eq_o
);
    
    logic                             isDouble_reg;
    logic                             int_sign_reg;
    logic [ 1:                     0] mode_reg;
    logic [ 1:   -(MWIDTH+GRS_WIDTH)] mul_areg;
    logic [ 1:   -(MWIDTH+GRS_WIDTH)] mul_breg;
    logic [ 0:   -(MWIDTH+GRS_WIDTH)] num_reg;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] den_sub_reg;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] rem_reg;
    logic [ 3: -2*(MWIDTH+GRS_WIDTH)] out_net;
    logic                             lt_net;
    logic                             eq_net;
    always_ff @( posedge clk ) begin
        isDouble_reg <= isDouble_i;
        int_sign_reg <= int_sign_i;
        mode_reg     <= mode_i;
        mul_areg     <= mul_ai;
        mul_breg     <= mul_bi;
        num_reg      <= num_i;
        den_sub_reg  <= den_sub_i;
        rem_reg      <= rem_i;
        out_o        <= out_net;
        lt_o         <= lt_net;
        eq_o         <= eq_net;
    end

    mod_dadda58 #(
        .MWIDTH(MWIDTH),
        .GRS_WIDTH(GRS_WIDTH)
    ) multiplier (
        .isDouble_i(isDouble_reg),
        .int_sign_i(int_sign_reg),
        .mode_i(mode_reg),
        .mul_ai(mul_areg),
        .mul_bi(mul_breg),
        .num_i(num_reg),
        .den_sub_i(den_sub_reg),
        .rem_i(rem_reg),
        .out_o(out_net),
        .lt_o(lt_net),
        .eq_o(eq_net)
    );

endmodule
