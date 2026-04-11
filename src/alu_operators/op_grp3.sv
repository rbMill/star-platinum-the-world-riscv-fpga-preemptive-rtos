module op_grp3 (
    input logic [63:0] opa_i,
    input logic [63:0] opb_i,
    input logic [4:0] ctrl_i,
    input logic [2:0] rm_i,
    output logic [63:0] out_o,
    output logic [4:0] flags_o
);

    /* verilator hier_block */

    logic [63:0] conv_o, sign_inj_o, comp_o;
    logic [3:0] conv_flags_o;
    logic sign_inj_nv_o;
    logic comp_nv_o;
    logic [9:0] classify_o;

    conv converter (
        .op_a_i(opa_i),
        .ctrl_i(ctrl_i),
        .rm_i(rm_i),
        .out(conv_o),
        .status_flags_o(conv_flags_o)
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
            out_o = conv_o;
            flags_o = {conv_flags_o[3], 1'b0, conv_flags_o[2:0]};
        end
        else if (ctrl_i[4:3] ==? 2'b0x && ctrl_i[2:0] inside {3'b111, 3'b110, 3'b101}) begin
            out_o = sign_inj_o;
            flags_o = {sign_inj_nv_o, 4'd0};
        end
        else if ((ctrl_i[4:3] ==? 2'b0x && (ctrl_i[2:0] inside {3'h0, 3'h1, 3'h2})) || (ctrl_i ==? 5'b101xx)) begin
            out_o = comp_o;
            flags_o = {comp_nv_o, 4'd0};
        end
        else if (ctrl_i ==? 5'b1001x) begin
            out_o = classify_o;
            flags_o = 5'd0;
        end
        else if (ctrl_i ==? 5'b0x011) begin
            out_o = opa_i;
            flags_o = 5'd0;
        end
        else begin
            out_o = 0;
            flags_o = 0;
        end 
    end
    
endmodule