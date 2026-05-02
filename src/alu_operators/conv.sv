import typedefs::*;

module conv (
    input logic             clk,
    input logic             rst_n,
    input logic     [63:0]  op_a_i,
    input logic     [4:0]   ctrl_i,
    input logic     [2:0]   rm_i,
    input logic             valid_i,
    input logic             ack_i,
    output logic    [63:0]  out,
    output logic    [3:0]   status_flags_o, // {NV, OF, UF, NX}
    output logic            valid_o
);

    // SHIFTER AND ADDSUB BLOCK
    logic [105:0] shifter_in;
    logic [105:0] shift_out_unbuffed;
    logic [105:0] shift_out;
    logic [5:0]   shift_count;
    logic         lr;

    logic mode;
    logic [12:0] addsub_a, addsub_b;
    logic [12:0] addsub_out;
    logic [12:0] addsub_out_buffered;

    // INT to FP --------------------------------------------------------------------------------------------------------
    logic [31:0] abs_value;
    logic [5:0] zero_count;
    // logic [51:0] mantissa_buf;
    logic [10:0] bias_ifp;
    logic overflow_buf, underflow_buf, inexact_buf;

    logic [63:0] i2f_round_out;

    logic [63:0] i2f_o;
    logic [3:0] i2f_sf_o;

    // FP to INT ----------------------------------------------------------------------------------------------------------
    logic sign;
    logic [10:0] exp_in;
    logic [10:0] bias_fpi;
    logic [51:0] mantissa;
    logic [51:0] mantissa_buffered;
    logic        hidden_bit;
    logic [31:0] int_buf;
    logic [63:0] int_out;
    logic        nx_o;

    logic [52:0] grs_i;
    logic [31:0] f2i_round_i;

    logic [63:0] f2i_o;
    logic [3:0] f2i_sf_o;

    // FP64 to FP32 ----------------------------------------------------------------------------------------------------------

    logic of_buf, uf_buf, nx_buf;
    logic [3:0] status_flags_buf;
    logic [2:0] grs_ff;
    logic [63:0] round_out;
    logic [10:0] old_exp_i;
    logic [51:0] unrounded_i;
    logic [10:0] exp_abs;

    logic [63:0] dpsp_o;
    logic [3:0] dpsp_sf_o;

    //FP32 TO FP64 ----------------------------------------------------------------------------------------------------------
    logic [51:0] normalized_unbuffed;
    logic [51:0] normalized;
    logic [10:0] final_exp;
    logic [2:0] grs_bits;
    
    logic [63:0] spdp_o;
    logic [3:0] spdp_sf_o;

    b_shift #(106) shifter (   .in(shifter_in),
                               .lr(lr),
                               .s(shift_count),
                               .m(0),
                               .out(shift_out_unbuffed));


    always_ff @( posedge clk ) begin : valid_o_update
        if (~rst_n | ack_i)
            valid_o <= 1'b0;
        else if (valid_i)
            valid_o <= 1'b1;
    end


    always_ff @( posedge clk ) begin : shift_out_update
        shift_out <= shift_out_unbuffed;
    end


    always_comb begin : SHIFTER_CONFIG
        if (&ctrl_i[4:3] & ~^ctrl_i[1:0] ) begin //f2i
            shifter_in = {53'd0, hidden_bit, mantissa};
            shift_count = addsub_out[5:0];
            lr = 0;   
        end
        else if (^ctrl_i[4:3] & ctrl_i[0] ) begin
            shifter_in = {1'b1,op_a_i[51:0], 52'd0};
            shift_count = addsub_out[12] ? ~addsub_out : 1;
            lr = 1;
        end
        else begin
            shifter_in = {74'd0, abs_value};
            shift_count = zero_count;
            lr = 0; 
        end            
    end

    addsub #(13) exp_addsub (.mode_i(mode),
                      .opa_i(addsub_a),
                      .opb_i(addsub_b),
                      .out(addsub_out));


    always_ff @( posedge clk ) begin : addsub_out_update
        addsub_out_buffered <= addsub_out;
    end


    always_comb begin : ADDSUB_CONFIG
       if (&ctrl_i[4:3]) begin
            if (^ctrl_i[1:0]) begin
                mode = 1;
                addsub_a = bias_ifp;
                addsub_b = zero_count;
            end
            else begin
                mode = 1;
                addsub_a = exp_in;
                addsub_b = bias_fpi;
            end
       end
        else begin
                mode = ctrl_i[0];
                addsub_a = ctrl_i[0] ? op_a_i[62:52] : op_a_i[59:52];
                addsub_b = 11'd896;
        end    
    end



    always_comb begin : PREPROCESS_INT
        abs_value = ctrl_i[2] ?  op_a_i : (op_a_i[31] ? (~op_a_i + 1) : op_a_i);     
        bias_ifp = ctrl_i[0] ?  11'd1054 : 11'd158;  
    end
    
    leadzero lz (.in(abs_value), 
                 .out(zero_count));

    rounder i2f_round ( .sign_i((op_a_i[31] & !ctrl_i[2])),
                        .isDouble_i(0),
                        .rm_i(rm_t'(rm_i)),
                        .grs_i({shift_out[7:6], |shift_out[5:0]}),
                        .unrounded_i({shift_out[30:8],29'd0}),
                        .old_exp_i(addsub_out_buffered[10:0]),
                        .fp_o(i2f_round_out),
                        .of_o(overflow_buf),
                        .uf_o(underflow_buf),
                        .nx_o(inexact_buf));

    always_comb begin : I2F_OUT
        if (ctrl_i[0]) begin
            if (ctrl_i[2]) begin
                i2f_o = |op_a_i ? {1'b0, addsub_out_buffered[10:0], shift_out[30:0],21'b0} : 64'd0;
                i2f_sf_o = 4'd0;
            end
            else begin
                i2f_o = |op_a_i ? {op_a_i[31], addsub_out_buffered[10:0], shift_out[30:0],21'b0} : 64'd0;
                i2f_sf_o = 4'd0;
            end
        end
        else begin
            i2f_o = |op_a_i ? i2f_round_out : 64'd0;
            i2f_sf_o[0] = inexact_buf;
            i2f_sf_o[3:1] = 0;
        end
    end


    always_ff @( posedge clk ) begin : mantissa_buffered_update
        mantissa_buffered <= mantissa;
    end


    always_comb begin : PREPROCESS_IN
        sign = op_a_i[63];
        exp_in = ctrl_i[1] ? op_a_i[62:52] : op_a_i[59:52];
        mantissa = ctrl_i[1] ? op_a_i[51:0] : {op_a_i[51:29], 29'd0};
        bias_fpi = ctrl_i[1] ? 1023 : 127;
        hidden_bit = |exp_in ? 1 : 0;
    end


    always_comb begin : F2I_ROUNDER_IN
        if (~|exp_in && |op_a_i[51:0])  begin
            f2i_round_i = 0;
            grs_i = 3'b001;
        end
        else if ((~ctrl_i[1] && exp_in == 8'b01111110) || (ctrl_i[1] && exp_in == 11'b01111111110)) begin
            f2i_round_i = 0;
            grs_i = {1'b1, mantissa_buffered[51:1]};
        end
        else if (addsub_out_buffered[12] & |exp_in) begin
            f2i_round_i = 0;
            grs_i = 3'b001;
        end
        else begin
            f2i_round_i = shift_out[83:52];
            grs_i = shift_out[51:0];
        end
    end
    
    conv_rounder rounder (  .op_a_i(f2i_round_i),
                            .sign_i(sign),
                            .grs_i(grs_i),
                            .rm_i(rm_i),
                            .out_o(int_buf),
                            .nx_o(nx_o)
                         );


    always_comb begin : F2I_OUT
            f2i_sf_o[2:1] = 0;

            if (~|op_a_i[62:0]) begin  // zero
                f2i_o = 64'd0;
                f2i_sf_o[3] = 0;
                f2i_sf_o[0] = 0;
            end
            else if ( ~ctrl_i[1] && (&exp_in && ~|mantissa_buffered)) begin //inf di pa sure
                f2i_sf_o[3] = 0;
                f2i_sf_o[0] = 0;
                f2i_o = ctrl_i[2] ? {64{1'b1}} : (sign ? {{33{1'b1}}, 31'd0} : {31{1'b1}}); 
            end
            else if ((&op_a_i[62:52] && ctrl_i[1] && |op_a_i[51:0]) || (&op_a_i[59:52] && ~ctrl_i[1] && |op_a_i[51:0]) ) begin // NaN
                f2i_o = ctrl_i[2] ? {64{1'b1}} : {31{1'b1}}; 
                f2i_sf_o[3] = 1;
                f2i_sf_o[0] = 0;  
            end
            else if (ctrl_i[1] && ((op_a_i[63:52] == 12'h41e && ctrl_i[2]) || (op_a_i[63:52] == 12'h41d && ~ctrl_i[2])) && (mantissa_buffered ==? 52'hffffffffffxxx) && (rm_i inside {3'd0, 3'd3, 3'd4})) begin
                f2i_o = ctrl_i[2] ? {64{1'b1}} : {31{1'b1}};
                f2i_sf_o[3] = 1'b1;
                f2i_sf_o[0] = 1'b0;
            end
            else if (((op_a_i ==? 64'hbfe0000000000000) && (rm_i == 3'd0))) begin
                f2i_o = 64'd0;
                f2i_sf_o[3] = 1'b0;
                f2i_sf_o[0] = 1'b1;
            end
            else if (ctrl_i[2] & sign) begin //unsigned with negative sign
                f2i_o = 0;

                if ((op_a_i == 64'h87e0000000000000 && ~ctrl_i[1]) ) begin
                    f2i_sf_o[3] = (rm_i inside {3'd2, 3'd4}) ? 1 : 0;
                    f2i_sf_o[0] = (rm_i inside {3'd2, 3'd4}) ? 0 : 1;
                end
                else if (ctrl_i[1] && (op_a_i ==? 64'hc1effffffffffxxx) && (rm_i inside {3'd0, 3'd2, 3'd4})) begin
                    f2i_sf_o[3] = 0;
                    f2i_sf_o[0] = 1;
                end
                else if (~addsub_out_buffered[12] | rm_i == 3'b010 | (exp_in == 8'b01111110 & ~rm_i[0] & ~ctrl_i[1]) | (exp_in == 11'b01111111110 & ~|rm_i[1:0] & ctrl_i[1])) begin
                    f2i_sf_o[3] = 1;
                    f2i_sf_o[0] = 0;
                end
                else begin
                    f2i_sf_o[3] = 0;
                    f2i_sf_o[0] = 1;
                end
            end
            else if (((ctrl_i == 5'b11000) && (op_a_i == 64'h89e0000000000000)) || ((ctrl_i == 5'b11011) && (op_a_i == 64'hc1e0000000000000))) begin
                f2i_sf_o[3] = 0;
                f2i_sf_o[0] = 0;
                f2i_o ={{33{1'b1}}, 31'd0};
            end
            else if ((addsub_out_buffered > (ctrl_i[2] ? 31: 30)) & ~addsub_out_buffered[12]) begin //overflow
                f2i_sf_o[3] = 1;
                f2i_sf_o[0] = 0;
                f2i_o = ctrl_i[2] ? {64{1'b1}} : (sign ? {{33{1'b1}}, 31'd0} : {31{1'b1}});    
            end
            else begin
                f2i_o = ctrl_i[2] ? int_buf : (sign ? ~int_buf + 1 : int_buf);
                f2i_sf_o[0] = nx_o;
                f2i_sf_o[3] = 0;
            end
    end    

    always_comb begin : EXP_ABS
        exp_abs = ~addsub_out_buffered + 1;
        status_flags_buf[3] = 1'b0;
    end

    always_comb begin : ROUNDER_IN
        if (addsub_out_buffered[12]) begin
            old_exp_i = 0;
            unrounded_i = (exp_abs < 52) ? {shift_out[105:83], 29'd0} : 0;
            grs_ff[2:1] = (exp_abs < 52) ? shift_out[82:81] : shifter_in[105:104];
            grs_ff[0] = (exp_abs < 52) ? |shift_out[80:0] : |shifter_in[103:0];
        end
        else if (addsub_out_buffered == 0) begin
            old_exp_i = 0;
            unrounded_i = {1'b1, op_a_i[51:30], 29'd0};
            grs_ff[2:1] = op_a_i[29:28];
            grs_ff[0] = |op_a_i[27:0];
        end
        else if (|addsub_out_buffered[11:8] & ~(&op_a_i[62:52] & ~op_a_i[52])) begin
            old_exp_i = 8'b11111111;
            unrounded_i = 0;
            grs_ff = 3'b100;
       end
       else begin
            old_exp_i = addsub_out_buffered[7:0];
            unrounded_i = {op_a_i[51-:23], 29'd0};
            grs_ff[2:1] = op_a_i[28:27];
            grs_ff[0] = |op_a_i[26:0];
       end
    end
    
    rounder round ( .sign_i(sign),
                    .isDouble_i(~ctrl_i[0]),
                    .rm_i(rm_t'(rm_i)),
                    .grs_i (ctrl_i[0] ? grs_ff : 3'b0),
                    .unrounded_i(unrounded_i),
                    .old_exp_i(old_exp_i),
                    .fp_o(round_out),
                    .of_o(status_flags_buf[2]),
                    .uf_o(status_flags_buf[1]),
                    .nx_o(status_flags_buf[0]));

    always_comb begin : FP64_TO_FP32_OUT
        if (~|op_a_i[62:0]) begin
            dpsp_o = {sign, 63'd0};
            dpsp_sf_o = 4'd0;
        end
        else if (&op_a_i[62:52] & |op_a_i[51:0]) begin
            dpsp_o = {4'd0, {9{1'b1}}, 51'd0};
            dpsp_sf_o[3] = op_a_i[51] ? 0 : 1;
            dpsp_sf_o[2:0] = 0;      
        end
        else if (&op_a_i[62:52] & ~|op_a_i[51:0]) begin
            dpsp_o = {sign, {3{1'b0}}, {8{1'b1}}, {52{1'b0}}};
            dpsp_sf_o = 4'd0;
        end
        else begin
            dpsp_o = round_out;
            dpsp_sf_o = status_flags_buf;
        end
    end

    normalizer norm ( .isDouble_i(~ctrl_i[0]),
                      .isInt_n('0),  
                      .unnormalized_i({3'b000, op_a_i[51:28], 32'd0}),
                      .old_exp_i(addsub_out),
                      .normalized_o(normalized_unbuffed),
                      .new_exp_o(final_exp),
                      .grs_o(grs_bits));    


    always_ff @( posedge clk ) begin : normalized_update
        normalized <= normalized_unbuffed;
    end

    always_comb begin : FP32_TO_FP64_OUT
        spdp_sf_o[2:0] = 3'd0;

        if (~|op_a_i[62:0]) begin 
            spdp_o = {sign, 63'd0}; 
            spdp_sf_o[3] = 1'd0;
        end
        else if (~|op_a_i[59:52] && |op_a_i[51:29]) begin
            spdp_o = {sign, final_exp, normalized};
            spdp_sf_o[3] = 0; 
        end
        else if (&op_a_i[59:52] && ~|op_a_i[51:28]) begin
            spdp_o = {sign, 11'b11111111111, 52'd0};
            spdp_sf_o[3] = 0;
        end
        else if (&op_a_i[59:52] && |op_a_i[51:28]) begin
            spdp_o = {1'b0, {12{1'b1}}, 51'd0};
            spdp_sf_o[3] = op_a_i[51] ? 0 : 1;
        end
        else begin
            spdp_o = {sign, addsub_out_buffered[10:0], op_a_i[51-:23], 29'd0};
            spdp_sf_o[3] = 0;
        end
    end

    //OUTPUT -----------------------------------------------------------------------------------------------------------
    always_comb begin : OUT_STATUSFLAGS
        if (&ctrl_i[4:3]) begin
            if (^ctrl_i[1:0]) begin
                out = i2f_o;
                status_flags_o = i2f_sf_o;
            end
            else begin
                out = f2i_o;
                status_flags_o = f2i_sf_o; 
            end
        end
        
        else begin
            if (ctrl_i[0]) begin
                out = dpsp_o;
                status_flags_o = dpsp_sf_o;
            end
            else begin
                out = spdp_o;
                status_flags_o = spdp_sf_o;
            end
        end
    end
endmodule