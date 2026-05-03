module alu_top_wrapper (
    input   logic        clk,
    input   logic        rst_n,
    input   logic        valid_i,
    input   logic        fpdisable_i,
    input   logic        ack_i,
    input   logic [ 1:0] whichOperand_i,
    input   logic [63:0] op_i,
    input   logic [ 1:0] opgroup_i,
    input   logic [ 4:0] ctrl_i,
    input   logic [ 2:0] rm_i,
    input   logic [ 2:0] drm_i,
    output  logic [63:0] out_o,
    output  logic [ 4:0] flags_o,
    output  logic        valid_o
);
    logic        ninit_done;
    logic        alu_valid_i;
    logic [63:0] opa_i;
    logic [63:0] opb_i;
    logic [63:0] opc_i;

    always_ff @( posedge clk ) begin : OPERAND_STORE
        if (!rst_n | !valid_i) begin
            opa_i       <= 0;
            opb_i       <= 0;
            opc_i       <= 0;
            alu_valid_i <= 0;
        end
        else if (whichOperand_i == 0) begin
            opa_i <= op_i;
        end
        else if (whichOperand_i == 1) begin
            opb_i <= op_i;
        end
        else if (whichOperand_i == 2) begin
            opc_i <= op_i;
        end
        else if (whichOperand_i == 3) begin
            alu_valid_i <= 1;
        end
    end

    // sep_alu_top alu_top (
    //     .valid_i(alu_valid_i),
    //     .*
    // );

    alu_top alu_top (
        .valid_i(alu_valid_i),
        .*
    );

endmodule