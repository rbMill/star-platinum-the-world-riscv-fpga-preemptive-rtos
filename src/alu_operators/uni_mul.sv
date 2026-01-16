`ifdef VERILATOR
    `include "src/alu_operators/wallace.sv"
    `include "src/alu_operators/addsub.sv"
    `include "src/alu_operators/kogge.sv"
    `include "src/alu_operators/norm_unimul.sv"
    `include "src/alu_operators/rounder.sv"
    `include "include/typedefs.sv"
`endif

/*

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
    input   logic   [63:0]    op_a,
    input   logic   [63:0]    op_b,
    input   logic   [2:0]     ctrl,
    input   logic   [2:0]     rm,
    output  logic   [63:0]    out,
    output  logic             of,
    output  logic             uf,
    output  logic             nx);

    //CORE MULTIPLIER
    logic [105:0] mul_out;
    logic [52:0]  mul_a;
    logic [52:0]  mul_b;

    
    wallace mul( .op_a(mul_a), 
                 .op_b(mul_b),
                 .prod(mul_out));
    

    //FLOATING POINT 
    logic        out_sign_fp;

    always_comb begin : FP_SIGN
        out_sign_fp = op_a[63] ^ op_b[63];
    end
    
    logic [10:0] out_exp;
    logic [10:0] exp_sum;
    logic [10:0] bias;

    kogge #(EWIDTH) add_exp (.cin(1'b0),
                                 .op_a(op_a[62:52]),
                                 .op_b(op_b[62:52]),
                                 .sum(exp_sum)); 

    addsub #(EWIDTH) exp (.mode(1),
                          .op_a(exp_sum),
                          .op_b(bias),
                          .out(out_exp));

    always_comb begin : FP_EXPONENT
        bias = ctrl[1] ? 11'd1023 : 11'd127; //DOUBLE OR SINGLE BIAS
    end

    logic [31:0] int_a, int_b;
    always_comb begin : FP_MANTISSA
        if (ctrl[2]) begin
            mul_a = ctrl[1] ? op_a[51:0] : {  29'd0, op_a[51 -: 23]};
            mul_b = ctrl[1] ? op_b[51:0] : {  29'd0, op_b[51 -: 23]};
            
        end



        mul_a = ctrl[2] ? op_a[51:0] : int_a;
        mul_b = ctrl[2] ? op_b[51:0] : int_b;

        mul_a[52] = |op_a[63:52] ? 1'b1 : 1'b0;  //HIDDEN BIT
        mul_b[52] = |op_b[63:52] ? 1'b1 : 1'b0;
    end

    logic [51:0] normalized;
    logic [10:0] final_exp;
    logic [-1:-3] grs_bits;
    norm_unimul norm ( .isDouble(ctrl[1]),
                       .unnormalized(mul_out),
                       .old_exp(out_exp),
                       .normalized(normalized),
                       .new_exp(final_exp),
                       .grs_o(grs_bits));

    logic [63:0] fp_o;
    logic        overflow_buf, underflow_buf, inexact_buf;
    rounder round ( .sign(out_sign_fp),
                    .isDouble(ctrl[1]),
                    .rm(rm),
                    .grs_i(grs_bits),
                    .unrounded(normalized),
                    .old_exp(final_exp),
                    .fp_o(fp_o),
                    .of(overflow_buf),
                    .uf(underflow_buf),
                    .nx(inexact_buf));
    
    always_comb begin
        of      = ctrl[2] && overflow_buf;
        uf      = ctrl[2] && underflow_buf;
        nx      = ctrl[2] && inexact_buf;
    end

    logic sign_int;
    logic [63:0] out_int;
    always_comb begin : INT_MUL
        int_a = ctrl[1] ? (ctrl[0] ? op_a[32:0] : op_a[31:0]) : op_a[31:0];
        int_b = ctrl[1] ? op_b[32:0] :op_b[31:0];

        sign_int = op_a[32] ^ op_b[32];

        out_int = ctrl[1] ? (ctrl[0] ? mul_out[63:0] : {op_a[31], mul_out[62:0]}) : {sign_int, mul_out[62:0]};
    end 

    always_comb begin : OUTPUT_ASSIGNMENT
        case (ctrl)
            3'b000: out = {32'd0, out_int[31:0]};
            3'b001: out = {32'd0, out_int[63:32]};
            3'b010: out = {32'd0, out_int[63:32]};
            3'b011: out = {32'd0, out_int[63:32]};
            3'b100: out = fp_o;
            3'B101: out = 64'd0;
            3'b110: out = fp_o;
            3'b111: out = 64'd0;
        endcase
    end

endmodule


