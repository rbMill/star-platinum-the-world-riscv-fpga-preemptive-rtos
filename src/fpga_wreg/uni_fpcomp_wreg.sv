module uni_fpcomp_wreg (
    input  logic        clk,
    input  logic [63:0] opa_i,
    input  logic [63:0] opb_i,
    input  logic [3:0]  ctrl_i,
    output logic [63:0] out_o,
    output logic        nv_o
);

    logic [63:0] opa_reg;
    logic [63:0] opb_reg;
    logic [3:0]  ctrl_reg;
    logic [63:0] out_net;
    logic        nv_net;

    uni_fpcomp comp (.opa_i(opa_reg),
                     .opb_i(opb_reg),
                     .ctrl_i(ctrl_reg),
                     .out_o(out_net),
                     .nv_o(nv_net));

    always_ff @( posedge clk ) begin
        opa_reg     <= opa_i;
        opb_reg     <= opb_i;
        ctrl_reg    <= ctrl_i;
        out_o       <= out_net;
        nv_o        <= nv_net;
    end

endmodule
