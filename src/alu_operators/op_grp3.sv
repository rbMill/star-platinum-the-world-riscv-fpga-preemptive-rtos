module op_grp3 (
    input logic        clk,
    input logic        rst_n,
    input logic [63:0] opa_i,
    input logic [63:0] opb_i,
    input logic [4:0] ctrl_i,
    input logic [2:0] rm_i,
    input logic       valid_i,
    input logic       ack_i,
    output logic [63:0] out_o,
    output logic [4:0] flags_o,
    output logic       valid_o
);

    /* verilator hier_block */

    logic [63:0] conv_o, sign_inj_o, comp_o;
    logic [3:0] conv_flags_o;
    logic sign_inj_nv_o;
    logic comp_nv_o;
    logic [9:0] classify_o;

    logic conv_valid_i;
    logic conv_valid_o;
    

    conv converter (
        .clk   (clk),
        .rst_n (rst_n),
        .op_a_i(opa_i),
        .ctrl_i(ctrl_i),
        .rm_i(rm_i),
        .valid_i (conv_valid_i),
        .ack_i  (ack_i),
        .out(conv_o),
        .status_flags_o(conv_flags_o),
        .valid_o (conv_valid_o)
    );

    sign_inj sign_injection (
        .opa_i(opa_i),
        .opb_i(opb_i),
        .ctrl_i(ctrl_i),
        .out(sign_inj_o),
        .nv_o(sign_inj_nv_o)
    );

    uni_fpcomp comparator (
        .opa_i(opa_i),
        .opb_i(opb_i),
        .ctrl_i(ctrl_i),
        .out_o(comp_o),
        .nv_o(comp_nv_o)
    );

    fp_classify classf (
        .rs1_i(opa_i),
        .ctrl_i(ctrl_i), 
        .rd_o(classify_o) 
    );


    always_comb begin : grp3_out
        if ((ctrl_i[4:3] == 2'b11) || ((ctrl_i[4:3] == 2'b10) && (ctrl_i[2:0] inside {3'd0, 3'd1}))) begin
            conv_valid_i = valid_i;
            out_o = conv_o;
            flags_o = {conv_flags_o[3], 1'b0, conv_flags_o[2:0]};
            valid_o = conv_valid_o;
        end
        else if (ctrl_i[4:3] ==? 2'b0x && ctrl_i[2:0] inside {3'b111, 3'b110, 3'b101}) begin
            conv_valid_i = 1'b0;
            out_o = sign_inj_o;
            flags_o = {sign_inj_nv_o, 4'd0};
            valid_o = valid_i;
        end
        else if ((ctrl_i[4:3] ==? 2'b0x && (ctrl_i[2:0] inside {3'h0, 3'h1, 3'h2})) || (ctrl_i ==? 5'b101xx)) begin
            conv_valid_i = 1'b0;
            out_o = comp_o;
            flags_o = {comp_nv_o, 4'd0};
            valid_o = valid_i;
        end
        else if (ctrl_i ==? 5'b1001x) begin
            conv_valid_i = 1'b0;
            out_o = classify_o;
            flags_o = 5'd0;
            valid_o = valid_i;
        end
        else if (ctrl_i ==? 5'b0x011) begin
            conv_valid_i = 1'b0;
            out_o = opa_i;
            flags_o = 5'd0;
            valid_o = valid_i;
        end
        else begin
            conv_valid_i = 1'b0;
            out_o = 0;
            flags_o = 0;
            valid_o = 0;
        end 
    end
    
endmodule