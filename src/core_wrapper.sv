`include "include/define.vh"
`define ASSIGN_OUTPUT_PORT(x) assign s_``x = bus.``x``;
`define ASSIGN_INPUT_PORT(x) assign bus.``x = s_``x``;


module core_wrapper #(
    parameter AXI_ID = 0
) (
    `RD_MASTER_AXI_IN_IF(),
    `RD_MASTER_AXI_OUT_IF(),
    `WR_MASTER_AXI_IN_IF(),
    `WR_MASTER_AXI_OUT_IF(),

    input   logic   clock,
    input   logic   reset_n
);

    axi_if  bus(clock, reset_n);

    riscv_core  #(AXI_ID) core    (.*);

    `ASSIGN_OUTPUT_PORT(axi_araddr)
    `ASSIGN_OUTPUT_PORT(axi_arburst)
    `ASSIGN_OUTPUT_PORT(axi_arid)
    `ASSIGN_OUTPUT_PORT(axi_arlen)
    `ASSIGN_OUTPUT_PORT(axi_arlock)
    `ASSIGN_OUTPUT_PORT(axi_arprot)
    `ASSIGN_INPUT_PORT(axi_arready)
    `ASSIGN_OUTPUT_PORT(axi_arsize)
    `ASSIGN_OUTPUT_PORT(axi_arvalid)

    `ASSIGN_OUTPUT_PORT(axi_awaddr)
    `ASSIGN_OUTPUT_PORT(axi_awburst)
    `ASSIGN_OUTPUT_PORT(axi_awid)
    `ASSIGN_OUTPUT_PORT(axi_awlen)
    `ASSIGN_OUTPUT_PORT(axi_awlock)
    `ASSIGN_OUTPUT_PORT(axi_awprot)
    `ASSIGN_INPUT_PORT(axi_awready)
    `ASSIGN_OUTPUT_PORT(axi_awsize)
    `ASSIGN_OUTPUT_PORT(axi_awvalid)

    `ASSIGN_INPUT_PORT(axi_bid)
    `ASSIGN_OUTPUT_PORT(axi_bready)
    `ASSIGN_INPUT_PORT(axi_bresp)
    `ASSIGN_INPUT_PORT(axi_bvalid)

    `ASSIGN_INPUT_PORT(axi_rdata)
    `ASSIGN_INPUT_PORT(axi_rid)
    `ASSIGN_INPUT_PORT(axi_rlast)
    `ASSIGN_OUTPUT_PORT(axi_rready)
    `ASSIGN_INPUT_PORT(axi_rresp)
    `ASSIGN_INPUT_PORT(axi_rvalid)

    `ASSIGN_OUTPUT_PORT(axi_wdata)
    `ASSIGN_OUTPUT_PORT(axi_wlast)
    `ASSIGN_INPUT_PORT(axi_wready)
    `ASSIGN_OUTPUT_PORT(axi_wstrb)
    `ASSIGN_OUTPUT_PORT(axi_wvalid)

    
endmodule