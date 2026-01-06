

module fp_comp #(
    localparam MWIDTH = 52,
    localparam EWIDTH = 11,
) (
    input   logic [63:0] opA,
    input   logic [63:0] opB,
    input   logic        isDouble;
    output  logic        gt,
    output  logic        lt,
    output  logic        eq
);

    logic [MWIDTH-1:0]  mant_A;
    logic [MWIDTH-1:0]  mant_B;
    logic [EWIDTH-1:0]  exp_A;
    logic [EWIDTH-1:0]  exp_B;
    logic               sign_A;
    logic               sign_B;
    
    always_comb begin   : PREPROCESSING
        mant_A  = opA[51:0];
        mant_B  = opB[51:0];
        exp_A   = opA[62:52];
        exp_B   = opB[62:52];
        sign_A  = opA[63];
        sign_B  = opB[63];
    end                 : PREPROCESSING
    
    

endmodule