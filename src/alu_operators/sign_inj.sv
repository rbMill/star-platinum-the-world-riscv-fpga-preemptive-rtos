module sign_inj (
    input logic      [63:0]  opa_i,
    input logic      [63:0]  opb_i,
    input logic      [1:0]   ctrl_i,
    output logic     [63:0]  out,
    output logic             nv_o
);
    
    logic sign_a, sign_b;
    logic [62:0] exp_mantissa_a;
    always_comb begin : PREPROCESS_IN
        sign_a = opa_i[63];
        sign_b = opb_i[63];
        exp_mantissa_a = opa_i[62:0];
    end

    always_comb begin : OUTPUT
        nv_o = 1'b0;

        if (opa_i == 64'h7FF8000000000000)  begin
            out = {4'd0, {9{1'b1}}, 51'd0};
        end
        else begin
           case (ctrl_i)
                3'd1: out = {(sign_a ^ sign_b), exp_mantissa_a}; 
                3'd2: out = {(~sign_b), exp_mantissa_a};
                3'd3: out = {sign_b, exp_mantissa_a};
                default:  out = 0;
            endcase 
        end
    end

endmodule