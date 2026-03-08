module fp_comp #(
    parameter MWIDTH = 52,
    parameter EWIDTH = 11
) (
    input   logic [63:0] opA,
    input   logic [63:0] opB,
    input   logic        isDouble,
    output  logic        gt,
    output  logic        lt,
    output  logic        eq,
    output  logic        nv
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
    
    // --------------
    // NaN detection
    logic isNaN_A, isNaN_B;
    always_comb begin
        isNaN_A = (exp_A == {EWIDTH{1'b1}}) && (mant_A != 0);
        isNaN_B = (exp_B == {EWIDTH{1'b1}}) && (mant_B != 0);
    end

    // Comparison
    always_comb begin
        if (isNaN_A || isNaN_B) begin
            gt = 1'b0; lt = 1'b0; eq = 1'b0;
        end else if (opA == opB) begin
            eq = 1'b1; gt = 1'b0; lt = 1'b0;
        end else if ($signed(opA) < $signed(opB)) begin
            lt = 1'b1; gt = 1'b0; eq = 1'b0;
        end else begin
            gt = 1'b1; lt = 1'b0; eq = 1'b0;
        end
    end

endmodule