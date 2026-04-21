module ref_decoder (
    input   logic                       clk,
    input   logic                       rst_n,
    input   integer                     ctrl_i,
    input   logic [2:0]                 rm_i,
    input   logic [2:0]                 drm_i,
    input   logic [63:0]                opa_i,
    input   logic [63:0]                opb_i,
    input   logic [63:0]                opc_i,
    output  logic [2:0][63:0]           ref_operands_o,
    output  fpnew_pkg::operation_e      ref_op_o,
    output  logic                       ref_opmod_o,
    output  fpnew_pkg::roundmode_e      ref_rnd_mode_o,
    output  fpnew_pkg::fp_format_e      ref_srcfmt_o,
    output  fpnew_pkg::fp_format_e      ref_dstfmt_o,
    output  fpnew_pkg::int_format_e     ref_intfmt_o
);

    logic [2:0]                 correct_rm;
    logic [2:0][63:0]           ref_operands_net;
    fpnew_pkg::operation_e      ref_op_net;
    logic                       ref_opmod_net;
    fpnew_pkg::roundmode_e      ref_rnd_mode_net;
    fpnew_pkg::fp_format_e      ref_srcfmt_net;
    fpnew_pkg::fp_format_e      ref_dstfmt_net;

    assign ref_intfmt_o = fpnew_pkg::INT32;
    assign correct_rm   = rm_i == 3'b111 ? drm_i : rm_i; 

    always_ff @( posedge clk ) begin
        if (!rst_n) begin
            ref_operands_o  <= '{0, 0, 0};
            ref_op_o        <= fpnew_pkg::ADD;
            ref_opmod_o     <= 0;
            ref_rnd_mode_o  <= fpnew_pkg::RNE;
            ref_srcfmt_o    <= fpnew_pkg::FP32;
            ref_dstfmt_o    <= fpnew_pkg::FP32;
        end
        else begin
            ref_operands_o  <= ref_operands_net;
            ref_op_o        <= ref_op_net;
            ref_opmod_o     <= ref_opmod_net;
            ref_rnd_mode_o  <= ref_rnd_mode_net;
            ref_srcfmt_o    <= ref_srcfmt_net;
            ref_dstfmt_o    <= ref_dstfmt_net;
        end
    end

    always_comb begin : operands
        case (ctrl_i) inside
            [23:26], 35, [45:48], 57, [66:69]: ref_operands_net = '{opa_i, opa_i, opa_i};
            [27:30],     [49:52]             : ref_operands_net = '{opc_i, opb_i, opa_i};
            [31:32]                          : ref_operands_net = '{opb_i, opa_i, {{32{1'b1}}, 32'h3f800000}};
            [53:54]                          : ref_operands_net = '{opb_i, opa_i,     64'h3FF0000000000000};

             33                             : begin
                ref_operands_net = '{ (correct_rm == 3'b010 ? {{32{1'b1}}, 32'h80000000} : {{32{1'b1}}, 32'h00000000}) , opb_i, opa_i};
             end

             55                             : begin
                ref_operands_net = '{ (correct_rm == 3'b010 ? 64'h80000000_00000000 : 64'h00000000_00000000) , opb_i, opa_i};
             end

            [36:43], 34, [58:65], 56         : ref_operands_net = '{64'd0, opb_i, opa_i};

            default                          : ref_operands_net = '{64'd0, 64'd0, 64'd0};
        endcase        
    end

    always_comb begin : op
        case (ctrl_i) inside
            [23:26]         : ref_op_net = fpnew_pkg::I2F;
            [27:28], [49:50]: ref_op_net = fpnew_pkg::FMADD;
            [29:30], [51:52]: ref_op_net = fpnew_pkg::FNMSUB;
            [31:32], [53:54]: ref_op_net = fpnew_pkg::ADD;
                33 ,     55 : ref_op_net = fpnew_pkg::MUL;
                34 ,     56 : ref_op_net = fpnew_pkg::DIV;
                35 ,     57 : ref_op_net = fpnew_pkg::SQRT;
            [36:38], [58:60]: ref_op_net = fpnew_pkg::CMP;
            [39:41], [61:63]: ref_op_net = fpnew_pkg::SGNJ;
            [42:43], [64:65]: ref_op_net = fpnew_pkg::MINMAX;
                45 ,     66 : ref_op_net = fpnew_pkg::F2F;
                46 ,     67 : ref_op_net = fpnew_pkg::CLASSIFY;
            [47:48], [68:69]: ref_op_net = fpnew_pkg::F2I;
            default         : ref_op_net = fpnew_pkg::ADD;
        endcase        
    end

    always_comb begin : op_mode
        case (ctrl_i) inside
            [25:26], [28:29], 32, 48, [50:51], 54, 69: ref_opmod_net = 1;
            default                                  : ref_opmod_net = 0;
        endcase
    end

    always_comb begin : rnd_mode
        case (ctrl_i)
            36, 41, 42, 58, 63, 64: ref_rnd_mode_net = fpnew_pkg::RNE;
            37, 40, 43, 59, 62, 65: ref_rnd_mode_net = fpnew_pkg::RTZ;
            38, 39, 60, 61        : ref_rnd_mode_net = fpnew_pkg::RDN;
            default               : ref_rnd_mode_net = fpnew_pkg::roundmode_e'(correct_rm);
        endcase     
    end

    always_comb begin : src_fmt
        case (ctrl_i) inside
            24, 26, [49:52], [53:65], [66:69]: ref_srcfmt_net = fpnew_pkg::FP64;
            default                          : ref_srcfmt_net = fpnew_pkg::FP32;
        endcase
    end

    always_comb begin : dst_fmt
        case (ctrl_i) inside
            24, 26, 45, [49:52], [53:65], [67:69]: ref_dstfmt_net = fpnew_pkg::FP64;
            default                              : ref_dstfmt_net = fpnew_pkg::FP32;
        endcase
    end

endmodule