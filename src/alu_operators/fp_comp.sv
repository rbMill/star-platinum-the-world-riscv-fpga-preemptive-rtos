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

    // Field extraction
    logic [MWIDTH-1:0]  mant_A;
    logic [MWIDTH-1:0]  mant_B;
    logic [EWIDTH-1:0]  exp_A;
    logic [EWIDTH-1:0]  exp_B;
    logic               sign_A;
    logic               sign_B;

    // Magnitude fields (declared at module scope to avoid latch warnings)
    logic [62:0] magA;
    logic [62:0] magB;

    // Section 1: Extraction
    always_comb begin : PREPROCESSING
        sign_A  = opA[63];
        sign_B  = opB[63];

            if (isDouble) begin
            // Double Precision: native fields
            exp_A   = opA[62:52];   // 11-bit exponent
            exp_B   = opB[62:52];
            mant_A  = opA[51:0];    // 52-bit mantissa
            mant_B  = opB[51:0];
        end else begin
            // Single Precision: padded into DP-sized fields
            exp_A   = {3'b000, opA[30:23]};   // 3 zeros + 8-bit exponent = 11 bits
            exp_B   = {3'b000, opB[30:23]};
            mant_A  = {opA[22:0], 29'd0};     // 23-bit mantissa + 29 zeros = 52 bits
            mant_B  = {opB[22:0], 29'd0};
        end
    end

    // Section 2: Special Case Detection
    logic isNaN_A, isNaN_B, isZero_A, isZero_B, isSubnormal_A, isSubnormal_B, isInf_A, isInf_B;
    always_comb begin : Detection
        if (isDouble) begin
            isNaN_A  = (&exp_A) && (|mant_A);
            isNaN_B  = (&exp_B) && (|mant_B);
            isZero_A = (exp_A == 0) && (mant_A == 0);
            isZero_B = (exp_B == 0) && (mant_B == 0);
            isSubnormal_A = (exp_A == 0) && (mant_A != 0);
            isSubnormal_B = (exp_B == 0) && (mant_B != 0);
            isInf_A = (&exp_A) && (mant_A == 0);
            isInf_B = (&exp_B) && (mant_B == 0);
        end else begin
            isNaN_A  = (&exp_A[7:0]) && (|mant_A);
            isNaN_B  = (&exp_B[7:0]) && (|mant_B);
            isZero_A = (exp_A[7:0] == 0) && (mant_A[51:29] == 0);
            isZero_B = (exp_B[7:0] == 0) && (mant_B[51:29] == 0);
            isSubnormal_A = (exp_A[7:0] == 0) && (mant_A != 0);
            isSubnormal_B = (exp_B[7:0] == 0) && (mant_B != 0);
            isInf_A = (&exp_A[7:0]) && (mant_A[51:29] == 0);
            isInf_B = (&exp_B[7:0]) && (mant_B[51:29] == 0);
        end
    end

    // Section 3: Comparison logic
    assign nv = isNaN_A | isNaN_B;

    always_comb begin : Comparator
        {gt, lt, eq} = 3'b000;

        // Default assignments for magA/magB
        magA = 63'd0;
        magB = 63'd0;

        if (isDouble) begin
            magA = opA[62:0];
            magB = opB[62:0];
        end else begin
            magA = {32'd0, opA[30:0]};
            magB = {32'd0, opB[30:0]};
        end

        if (nv) begin
            {gt, lt, eq} = 3'b000;
        end else if (isZero_A && isZero_B) begin
            eq = 1'b1;
        end else if (isInf_A || isInf_B) begin
            if (isInf_A && isInf_B) begin
                eq = (sign_A == sign_B);
                gt = (sign_A == 0 && sign_B == 1);
                lt = (sign_A == 1 && sign_B == 0);
            end else if (isInf_A) begin
                gt = (sign_A == 0);
                lt = (sign_A == 1);
            end else if (isInf_B) begin
                lt = (sign_B == 0);
                gt = (sign_B == 1);
            end
        end else if (sign_A != sign_B) begin
            gt = !sign_A;
            lt = sign_A;
        end else begin
            if (!sign_A) begin
                if      (magA > magB) {gt, lt, eq} = 3'b100;
                else if (magA < magB) {gt, lt, eq} = 3'b010;
                else                  {gt, lt, eq} = 3'b001;
            end else begin
                if      (magA < magB) {gt, lt, eq} = 3'b100;
                else if (magA > magB) {gt, lt, eq} = 3'b010;
                else                  {gt, lt, eq} = 3'b001;
            end
        end
    end
endmodule
