`ifdef VERILATOR
    `include "src/alu_operators/leadzero.sv"
    `include "src/alu_operators/b_shift.sv"
`endif 
/*

    NOTE: 
        Unnormalized Single Precision Mantissa must fill the upper bits of the Unnormalized Input
            Example -   0x4048F5C3 (3.14) where Mantissa = 23'h48F5C3
                        Input to the normalizer : unnormalized = {Carry, Hidden Bit ,Mantissa, GRS, 'd0};

        Unnormalized Double Precision
                        Input to the normalizer : unnormalized = {Carry, Hidden Bit ,Mantissa, GRS};

*/

module normalizer_wreg
(
    input  logic           clk,
    input  logic           isDouble,
    input  logic [53:-3]   unnormalized,
    input  logic [10: 0]   old_exp,                // MSB accounts for the Exponent Overflow in Multiplication
    output logic [51: 0]   normalized,
    output logic [10: 0]   new_exp,
    output logic [-1:-3]   grs_o
);

    logic           isDouble_reg;
    logic [53:-3]   unnormalized_reg;
    logic [10: 0]   old_exp_reg;     
    logic [51: 0]   normalized_net;
    logic [10: 0]   new_exp_net;
    logic [-1:-3]   grs_o_net;

    always_ff @( posedge clk ) begin
        isDouble_reg        <= isDouble;
        unnormalized_reg    <= unnormalized;
        old_exp_reg         <= old_exp;
        normalized          <= normalized_net;
        new_exp             <= new_exp_net;
        grs_o               <= grs_o_net;
    end

    normalizer norm (
        .isDouble(isDouble_reg),
        .unnormalized(unnormalized_reg),
        .old_exp(old_exp_reg),
        .normalized(normalized_net),
        .new_exp(new_exp_net),
        .grs_o(grs_o_net)
    );

endmodule