`ifdef VERILATOR
    `include "src/alu_operators/wallace.sv"
    `include "src/alu_operators/addsub.sv"
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/norm_unimul.sv"
    `include "src/alu_operators/rounder.sv"
    `include "include/typedefs.sv"
`endif

/*

INPUT: Double
        opa_i = { DoubleA[Sign],   DoubleA[Exp],   DoubleA[Mantissa]}
        opb_i = { DoubleB[Sign],   DoubleB[Exp],   DoubleB[Mantissa]}
        out  = {doubleOut[Sign], doubleOut[Exp], DoubleOut[Mantissa]}
                      63         |----62:52---|  |-------51:0-------| 

    Input: Single
        opa_i = { singleA[Sign],  3'd0,  singleA[Exp],   SingleA[Mantissa],  29'd0}
        opb_i = { SingleB[Sign],  3'd0,  SingleB[Exp],   SingleB[Mantissa],  29'd0}
        out  = {SingleOut[Sign], 3'd0, SingleOut[Exp], SingleOut[Mantissa], 29'd0}
                      63         |-------62:52------|  |-----------51:0----------| 

    Input: Int
        opa_i = {32'd0, intA}
        opb_i = {32'd0, intB}
        out  = {32'd0,  out}

    CTRL OPERATIONS
    000 - Int Mul
    001 - Int Mul High
    010 - Int Mul High (s)(U)
    011 - Int Mul High (U)
    100 - FP (Single) Mul
    101 - No Operation
    110 - FP (Double) Mul
    111 - No Operation

    */

import typedefs::rm_t;                        

module uni_mul # (
    localparam MWIDTH       = 52,                            // Double Precision Mantissa Width                         
    localparam EWIDTH       = 11                          // Double Precision Exponent Width
) ( 
    input   logic   [63:0]    opa_i,
    input   logic   [63:0]    opb_i,
    input   logic   [2:0]     ctrl_i,
    input   logic   [2:0]     rm_i,
    output  logic   [63:0]    out,
    output  logic             of_o,
    output  logic             uf_o,
    output  logic             nx_o);


//FLOATING POINT
    logic [63:0] fp_out;
    logic [63:0] round_out;
    logic out_sign_fp;

    always_comb begin : FP_IN_CLASSIFICATION
        if (~|opa_i[62:0] || ~|opb_i[62:0]) begin
            fp_out = {out_sign_fp,63'd0}; // Zero
        end
        else begin
            fp_out = round_out;  //OUTPUT FROM ROUNDER
        end
    end
  
    always_comb begin : FP_SIGN
        out_sign_fp = opa_i[63] ^ opb_i[63];
    end
    
    logic hidden_a, hidden_b;
    always_comb begin : HIDDEN_BIT
        hidden_a = |opa_i[62:52] ? 1'b1 : 1'b0;
        hidden_b = |opb_i[62:52] ? 1'b1 : 1'b0;
    end

    logic [10:0] bias;
    always_comb begin : BIAS
        bias = ctrl_i[1] ? 11'd1023 : 11'd127;
    end
    logic [10:0]  exp_a, exp_b;
    logic [12:0]  exp_sum;
    logic [12:0]  out_exp;
    always_comb begin : EQUIVALENT_EXPONENT
        exp_a = |opa_i[62:52] ? opa_i[62:52] : 11'd1;
        exp_b = |opb_i[62:52] ? opb_i[62:52] : 11'd1;
    end

    kogge #(13) add_exp (.cin_i(1'b0),
                                 .opa_i(exp_a),
                                 .opb_i(exp_b),
                                 .sum_o(exp_sum)); 

    addsub #(13) exp (.mode_i(1),
                          .opa_i(exp_sum),
                          .opb_i(bias),
                          .out(out_exp));

    //MANTISSA MULTIPLICATION
    logic [52:0] mul_a, mul_b;
    logic [31:0] int_a, int_b;
    logic [105:0] mul_out;
    always_comb begin : MUL_PREPROCESSING
        mul_a = ctrl_i[2] ? (ctrl_i[1] ? {hidden_a, opa_i[51:0]} : { 29'd0, hidden_a, opa_i[51:29]}) : int_a;
        mul_b = ctrl_i[2] ? (ctrl_i[1] ? {hidden_b, opb_i[51:0]} : { 29'd0, hidden_b, opb_i[51:29]}) : int_b;
    end

    wallace mul( .opa_i(mul_a), 
                 .opb_i(mul_b),
                 .prod_o(mul_out));

    //NORMALIZATION
    logic [51:0] normalized;
    logic [10:0] final_exp;
    logic [-1:-3] grs_bits;
    
    norm_unimul norm ( .isDouble_i(ctrl_i[1]),
                       .unnormalized_i(mul_out),
                       .old_exp_i(out_exp),
                       .normalized_o(normalized),
                       .new_exp_o(final_exp),
                       .grs_o(grs_bits));

    // ROUNDING
    logic        overflow_buf, underflow_buf, inexact_buf;
    rounder round ( .sign_i(out_sign_fp),
                    .isDouble_i(ctrl_i[1]),
                    .rm_i(rm_i),
                    .grs_i(grs_bits),
                    .unrounded_i(normalized),
                    .old_exp_i(final_exp),
                    .fp_o(round_out),
                    .of_o(overflow_buf),
                    .uf_o(underflow_buf),
                    .nx_o(inexact_buf));
    
    always_comb begin
        of_o      = (~|opa_i[62:0] || ~|opb_i[62:0]) ? 0 : (ctrl_i[2] && overflow_buf);
        uf_o      = (~|opa_i[62:0] || ~|opb_i[62:0]) ? 0 : (ctrl_i[2] && underflow_buf);
        nx_o      = (~|opa_i[62:0] || ~|opb_i[62:0]) ? 0 : (ctrl_i[2] && inexact_buf);
    end

    //INTEGER MULTIPLICATION
    logic sign_int;
    logic [31:0] abs_a, abs_b;
    logic [63:0] abs_int_out;
    logic [63:0] out_int;
    always_comb begin : INT_MUL
        abs_a = opa_i[31] ? (~opa_i[31:0] + 1) : opa_i[31:0];
        abs_b = opb_i[31] ? (~opb_i[31:0] + 1) : opb_i[31:0];
        int_a = ctrl_i[1] ? (ctrl_i[0] ? opa_i[31:0] : abs_a) : abs_a;
        int_b = ctrl_i[1] ? opb_i[31:0] : abs_b;

        sign_int = ctrl_i[1] ? opa_i[31] : (opa_i[31] ^ opb_i[31]);
        abs_int_out = sign_int ? (~mul_out[63:0] + 1) : mul_out[63:0];

        out_int = ctrl_i[1] ? (ctrl_i[0] ? mul_out[63:0] : abs_int_out) : abs_int_out;
    end 

    always_comb begin : OUTPUT_ASSIGNMENT
        case (ctrl_i)
            3'b000: out = {32'd0, out_int[31:0]};
            3'b001: out = {32'd0, out_int[63:32]};
            3'b010: out = {32'd0, out_int[63:32]};
            3'b011: out = {32'd0, out_int[63:32]};
            3'b100: out = fp_out;
            3'B101: out = 64'd0;
            3'b110: out = fp_out;
            3'b111: out = 64'd0;
        endcase
    end
endmodule