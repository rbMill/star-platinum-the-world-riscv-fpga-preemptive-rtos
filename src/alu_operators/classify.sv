module classify #(
    parameter MWIDTH = 52,
    parameter EWIDTH = 11
) (
    input   logic [63:0] rs1_i,
    input   logic        isDouble,
    output  logic [9:0]  rd_o
);

 // Section 0: Field Extraction 
    logic [EWIDTH-1:0] exp_d;
    logic [MWIDTH-1:0] mant_d;
    logic [7:0]        exp_s;
    logic [22:0]       mant_s;
    logic              sign;
    logic              qnan_bit;

// Section 1: Extraction
always_comb begin : PREPROCESSING
    exp_d    = '0;
    mant_d   = '0;
    exp_s    = '0;
    mant_s   = '0;
    qnan_bit = 1'b0;
    sign     = rs1_i[63];

    if (isDouble) begin
        exp_d    = rs1_i[62:52];
        mant_d   = rs1_i[51:0];
        qnan_bit = mant_d[51];
    end else begin
        exp_s    = rs1_i[59:52];
        mant_s   = rs1_i[51:29];
        qnan_bit = mant_s[22];
    end
end                 : PREPROCESSING


// Section 2: Classification Logic
    always_comb begin : CLASSIFY
        rd_o = 10'b0;

        if (isDouble) begin
            if (exp_d == 11'h7FF && mant_d == 0) begin
                rd_o = sign ? 10'b0000000001 : 10'b10000000; // -inf / +inf
            end else if (exp_d == 11'h7FF && mant_d != 0) begin
                rd_o = qnan_bit ? 10'b1000000000 : 10'b0100000000; // qNaN / sNaN
            end else if (exp_d == 0 && mant_d != 0) begin
                rd_o = sign ? 10'b00000100 : 10'b00100000; // -subn / +subn
            end else if (exp_d == 0 && mant_d == 0) begin
                rd_o = sign ? 10'b00001000 : 10'b00010000; // -0 / +0
            end else begin
                rd_o = sign ? 10'b00000010 : 10'b01000000; // -normal / +normal
            end
        end else begin
            if (exp_s == 8'hFF && mant_s == 0) begin
                rd_o = sign ? 10'b0000000001 : 10'b10000000; // -inf / +inf
            end else if (exp_s == 8'hFF && mant_s != 0) begin
                rd_o = qnan_bit ? 10'b1000000000 : 10'b0100000000; // qNaN / sNaN
            end else if (exp_s == 0 && mant_s != 0) begin
                rd_o = sign ? 10'b00000100 : 10'b00100000; // -subn / +subn
            end else if (exp_s == 0 && mant_s == 0) begin
                rd_o = sign ? 10'b00001000 : 10'b00010000; // -0 / +0
            end else begin
                rd_o = sign ? 10'b00000010 : 10'b01000000; // -normal / +normal
            end
        end
    end              : CLASSIFY

endmodule


