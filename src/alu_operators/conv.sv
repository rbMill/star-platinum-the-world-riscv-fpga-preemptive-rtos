`ifdef VERILATOR
    `include "src/alu_operators/b_shift.sv"
    `include "src/alu_operators/addsub.sv"
    `include "src/alu_operators/leadzero.sv"
    `include "src/alu_operators/conv_rounder.sv"
    `include "src/alu_operators/rounder.sv"
`endif 

module conv (
    input logic [63:0] op_a_i,
    input logic [4:0] ctrl_i,
    input logic [2:0] rm_i,
    output logic [63:0] out,
    output logic of_o,
    output logic uf_o,
    output logic nx_o
);

    // SHIFTER AND ADDSUB BLOCK
    logic [105:0] shifter_in;
    logic [105:0] shift_out;
    logic [5:0]   shift_count;
    logic         lr;

    b_shift #(106) shifter (   .in(shifter_in),
                               .lr(lr),
                               .s(shift_count),
                               .m(0),
                               .out(shift_out));

    always_comb begin : SHIFTER_CONFIG
        if (ctrl_i[2]) begin
            shifter_in = {74'd0, abs_value};
            shift_count = zero_count;
            lr = 0;    
        end
        else begin
            shifter_in = {53'd0, hidden_bit, mantissa};
            shift_count = addsub_out[5:0];
            lr = 1;
        end            
    end

    logic mode;
    logic [12:0] addsub_a, addsub_b;
    logic [12:0] addsub_out;
    addsub #(13) exp_addsub (.mode_i(mode),
                      .opa_i(addsub_a),
                      .opb_i(addsub_b),
                      .out(addsub_out));

    always_comb begin : ADDSUB_CONFIG
       if (^ctrl_i) begin
            if (ctrl_i[2]) begin
                mode = 1;
                addsub_a = exp_in;
                addsub_b = bias_fpi;
            end
            else begin
                mode = 1;
                addsub_a = bias_ifp;
                addsub_b = zero_count;
            end
       end
        else begin
                mode = ctrl_i[0];
                addsub_a = exp_in;
                addsub_b = 11'd896;
         end
    end

    // INT to FP
    logic [31:0] abs_value;
    logic [5:0] zero_count;
    logic [51:0] mantissa_buf;
    logic [10:0] bias_ifp;

    always_comb begin : PREPROCESS_INT
        abs_value = ctrl_i[1] ? (op_a_i[31] ? (~op_a_i + 1) : op_a_i) : op_a_i;     
        bias_ifp = ctrl_i[2] ?  1054 : 158;  
    end
    
    leadzero lz (.in(abs_value), 
                 .out(zero_count));

    // FP to INT
    logic sign;
    logic [10:0] exp_in;
    logic [10:0] bias_fpi;
    logic [51:0] mantissa;
    logic hidden_bit;
    logic [31:0] int_buf;
    logic [31:0] int_out;
    logic isDouble;

    always_comb begin : PREPROCESS_IN
        isDouble = (^ctrl_i[4:3] & ctrl_i[1]) | &ctrl_i[4:3] & ctrl_i[0];
        sign = op_a_i[63];
        exp_in = isDouble ? op_a_i[62:52] : op_a_i[59:52];
        mantissa = isDouble ? op_a_i[51:0] : op_a_i[51:28];
        bias_fpi = ctrl_i[1] ? 1023 : 127;
        hidden_bit = |exp_in ? 1 : 0;
    end


    conv_rounder rounder (  .op_a_i(shift_out[105:53]),
                            .sign_i(sign),
                            .grs_i(shift_out[52:0]),
                            .rm_i(rm_i),
                            .out_o(int_buf));

    always_comb begin : INT_OUT
        if (addsub_out[12]) begin
            int_out = 0;
        end
        else begin
            if (addsub_out > 31) begin
                int_out =  ctrl_i[0] ? {sign, 31'h7FFFFFFF} : 32'hFFFFFFFF;
            end
            else begin
                int_out = sign ? ~int_buf + 1 : int_buf;
            end
        end
    end


    // FP64 to FP32
    logic [2:0] grs_ff;
    logic [63:0] round_out;
    logic overflow_buf, underflow_buf, inexact_buf;
    always_comb begin : GRS
        grs_ff[2:1] = mantissa[27:26];
        grs_ff[0] = |mantissa[25:0];
    end
    rounder round ( .sign_i(sign),
                    .isDouble_i(~isDouble),
                    .rm_i(rm_i),
                    .grs_i(grs_ff),
                    .unrounded_i(mantissa[51:28]),
                    .old_exp_i(exp_in),
                    .fp_o(round_out),
                    .of_o(of_o),
                    .uf_o(uf_o),
                    .nx_o(nx_o));
    


    
    // CTRL
    always_comb begin : blockName
        case (ctrl_i)
            5'b10000: out = {op_a_i[31], addsub_out[10:0], shift_out[30 -:23],29'd0};
            5'b10001: out = {op_a_i[31], addsub_out[10:0], shift_out[30:0],21'b0}; 
            5'b10010: out = {1'b0, addsub_out[10:0], shift_out[30 -:23],29'd0};
            5'b10011: out = {1'b0, addsub_out[10:0], shift_out[30:0],21'b0};
            5'b10100: out = {32'd0, int_out};
            5'b10101: out = {32'd0, int_out};
            5'b10110: out = {32'd0, int_out};
            5'b10111: out = {32'd0, int_out};
            5'b11000: out = {sign, addsub_out[10:0], 29'd0,mantissa[51:28]};
            5'b11001: out = round_out;
            default: out = 0;
        endcase
    end

endmodule