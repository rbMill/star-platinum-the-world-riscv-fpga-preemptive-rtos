import typedefs::*;
module input_decoder (
    input   logic                       clk,
    input   logic                       rst_n,
    input   int                         ctrl_i,
    input   logic [2:0]                 rm_i,
    input   logic [2:0]                 drm_i,
    input   logic [63:0]                opa_i,
    input   logic [63:0]                opb_i,
    input   logic [63:0]                opc_i,

    // REF
    output  logic [2:0][63:0]           ref_operands_o,
    output  fpnew_pkg::operation_e      ref_op_o,
    output  logic                       ref_opmod_o,
    output  fpnew_pkg::roundmode_e      ref_rnd_mode_o,
    output  fpnew_pkg::fp_format_e      ref_srcfmt_o,
    output  fpnew_pkg::fp_format_e      ref_dstfmt_o,
    output  fpnew_pkg::int_format_e     ref_intfmt_o,

    // DUT
    output  logic [63:0]                dut_opa_o,
    output  logic [63:0]                dut_opb_o,
    output  logic [63:0]                dut_opc_o,
    output  logic [ 4:0]                dut_ctrl_o,
    output  rm_t                        dut_rm_o,
    output  rm_t                        dut_drm_o,
    output  logic [ 1:0]                dut_opgroup_o

);
    
    logic [63:0] prep_a;
    logic [63:0] prep_b;
    logic [63:0] prep_c;

    always_comb begin : PREP_OPERANDS
        case (ctrl_i) inside
            [19:26]: begin        // Use randomizer.opc for 1 input instructions
                prep_a = opb_i;
                prep_b = opb_i;
                prep_c = opb_i;
            end
            [44:48], [66:69]: begin        // Use randomizer.opc for 1 input instructions
                prep_a = opc_i;
                prep_b = opc_i;
                prep_c = opc_i;
            end
            [ 0:18]: begin       // Use randomizer.opb and randomizer.opc for 2-input instructions
                prep_a = opa_i;
                prep_b = opb_i;
                prep_c = 0;
            end
            [31:43], [53:65] : begin       // Use randomizer.opb and randomizer.opc for 2-input instructions
                prep_a = opb_i;
                prep_b = opc_i;
                prep_c = 0;
            end
            default: begin
                prep_a = opa_i;
                prep_b = opb_i;
                prep_c = opc_i;
            end
        endcase
    end

    dut_decoder dut (
        .opa_i(prep_a),
        .opb_i(prep_b),
        .opc_i(prep_c),
        .*
    );

    ref_decoder refmod (
        .opa_i(prep_a),
        .opb_i(prep_b),
        .opc_i(prep_c),
        .*
    );

endmodule