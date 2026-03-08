module alu_model (
    input   logic           clock,
    input   logic           reset_n,
    input   logic   [ 3:0]  block,
    input   logic   [ 2:0]  ctrl,
    input   logic   [ 2:0]  rm,
    input   logic   [63:0]  op1,
    input   logic   [63:0]  op2,
    input   logic   [63:0]  op3,
    output  logic   [63:0]  alu_result,
    output  logic           alu_done,
    output  logic   [ 4:0]  fpu_flags
);

    logic signed [31:0] op1_signed;
    logic signed [31:0] op2_signed;

    always_comb begin : result_update
        logic [63:0] unsigned_mul;
        logic [63:0] sign_unsigned;
        logic [63:0] signed_mul;
        
        op1_signed = op1;
        op2_signed = op2;

        unsigned_mul = op1[31:0] * op2[31:0];
        sign_unsigned = op1_signed * op2[31:0];
        signed_mul = op1_signed * op2_signed;


        case (block)

            // Logical Ops
            4'h0   : case (ctrl)
                3'h0   :    alu_result = op1 ^ op2;
                3'h1   :    alu_result = op1 | op2;
                3'h2   :    alu_result = op1 & op2;
                3'h3   :    alu_result = op1[31:0] << op2[4:0];
                3'h4   :    alu_result = op1[31:0] >> op2[4:0];
                3'h5   :    alu_result = op1_signed >>> op2[4:0];
                default:    alu_result = 64'bX;
            endcase

            // Integer Compare
            4'h1   : case (ctrl)
                3'h0   :    alu_result = {63'b0, op1_signed <  op2_signed};
                3'h1   :    alu_result = {63'b0, op1[31:0]  <  op2[31:0] };
                3'h2   :    alu_result = {63'b0, op1_signed >= op2_signed};
                3'h3   :    alu_result = {63'b0, op1[31:0]  >= op2[31:0] };
                3'h4   :    alu_result = {63'b0, op1[31:0] == op2[31:0]};
                3'h5   :    alu_result = {63'b0, op1[31:0] != op2[31:0]}; 
                default:    alu_result = 64'bX;
            endcase

            // Add/Sub
            4'h2   : case (ctrl)
                3'h0   :    alu_result = op1 + op2;
                3'h1   :    alu_result = op1 - op2; 
                default:    alu_result = 64'bX;
            endcase

            // Mul
            4'h3   : case (ctrl)
                3'h0   :    alu_result = unsigned_mul[31: 0];
                3'h1   :    alu_result = signed_mul[63:32];
                3'h2   :    alu_result = sign_unsigned[63:32];
                3'h3   :    alu_result = unsigned_mul[63:32];
                default:    alu_result = 64'bX;
            endcase

            // Div
            // 4'h4   : case (ctrl)
            //     3'h0   :    alu_result = op1_signed / op2_signed;
            //     3'h1   :    alu_result = op1_signed % op2_signed;
            //     3'h2   :    alu_result = op1 / op2;
            //     3'h3   :    alu_result = op1 % op2; 
            //     default:    alu_result = 64'bX;
            // endcase


            default: alu_result = 64'bX;
        endcase
    end

    always_comb begin : flags_update
        alu_done = 1'b1;
        fpu_flags = 5'b0;
    end
    
endmodule