`ifdef VERILATOR
    `include "src/alu_operators/b_shift.sv"
    `include "src/alu_operators/addsub.sv"
    `include "src/alu_operators/magcomp.sv"
`endif 

    /*
    
        Input: DOUBLE
        manta_i = mant_doubleA
        mantb_i = mant_doubleB
        expa_i  = exp_doubleA
        expb_i  = exp_doubleB

        Input: SINGLE
        manta_i = {mant_singleA, 29'd0}
        mantb_i = {mant_singleB, 29'd0}
        expa_i  = {3'd0, exp_singleA}
        expb_i  = {3'd0, exp_singleB}

    */

module aligner_wreg #(
    parameter   FACTOR      = 1,
    parameter  MWIDTH      = 52*FACTOR,                    // Double Precision Mantissa Width                         
    parameter  EWIDTH      = 11,                           // Double Precision Exponent Width
    parameter  GRSWIDTH    = 3,                            // Guard, Round, Sticky Bit
    parameter  EFF_WIDTH   = MWIDTH + GRSWIDTH            // Mantissa, GRS Bits
) (
    input   logic               clk,
    input   logic               isDouble,
    input   logic [ MWIDTH-1:0] manta_i,
    input   logic [ MWIDTH-1:0] mantb_i,
    input   logic [       10:0] expa_i, 
    input   logic [       10:0] expb_i, 
    output  logic [EFF_WIDTH:0] manta_o,                     // Hidden, Mantissa, GRS
    output  logic [EFF_WIDTH:0] mantb_o,                     // Hidden, Mantissa, GRS
    output  logic [       10:0] exp_o
);

    logic               isDouble_reg;
    logic [ MWIDTH-1:0] manta_i_reg;
    logic [ MWIDTH-1:0] mantb_i_reg;
    logic [       10:0] expa_i_reg;
    logic [       10:0] expb_i_reg;
    logic [EFF_WIDTH:0] manta_o_net;      
    logic [EFF_WIDTH:0] mantb_o_net;      
    logic [       10:0] exp_o_net;

    always_ff @( posedge clk ) begin
        isDouble_reg    <= isDouble;
        manta_i_reg     <= manta_i;
        mantb_i_reg     <= mantb_i;
        expa_i_reg      <= expa_i;
        expb_i_reg      <= expb_i;
        manta_o         <= manta_o_net;   
        mantb_o         <= mantb_o_net;   
        exp_o           <= exp_o_net;
    end   

    aligner align (
        .isDouble(isDouble_reg),
        .manta_i(manta_i_reg),
        .mantb_i(mantb_i_reg),
        .expa_i(expa_i_reg), 
        .expb_i(expb_i_reg), 
        .manta_o(manta_o_net),                     
        .mantb_o(mantb_o_net),                     
        .exp_o(exp_o_net)
    );

endmodule