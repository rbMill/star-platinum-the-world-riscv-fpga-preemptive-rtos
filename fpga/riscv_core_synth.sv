// The core with plain ports, used only to check synthesis.
// Vivado needs plain ports on the top module, and riscv_core has interfaces.
module riscv_core_synth (
    input   logic           clock,
    input   logic           reset_n,
    input   logic   [63:0]  mtime,
    input   logic           soft_intr,
    input   logic           timer_intr,
    input   logic           irq_uart,

    // Memory inputs, bit 0 = instruction bus, bit 1 = data bus
    input   logic   [ 1:0]  arready, rvalid, rlast, awready, wready, bvalid,
    input   logic   [31:0]  rdata0, rdata1,
    input   logic   [ 1:0]  bresp,

    output  logic   [ 1:0]  arvalid, rready, awvalid, wvalid, wlast, bready, arlock, awlock,
    output  logic   [31:0]  araddr0, araddr1, awaddr, wdata,
    output  logic   [ 7:0]  arlen0, arlen1, awlen,
    output  logic   [ 2:0]  arsize, awsize,
    output  logic   [ 3:0]  wstrb,
    output  logic   [36:0]  aruser
);
    axi_if bus0 (clock, reset_n);
    axi_if bus1 (clock, reset_n);

    riscv_core core (.*);

    assign {bus1.axi_arready, bus0.axi_arready} = arready;
    assign {bus1.axi_rvalid,  bus0.axi_rvalid}  = rvalid;
    assign {bus1.axi_rlast,   bus0.axi_rlast}   = rlast;
    assign {bus1.axi_awready, bus0.axi_awready} = awready;
    assign {bus1.axi_wready,  bus0.axi_wready}  = wready;
    assign {bus1.axi_bvalid,  bus0.axi_bvalid}  = bvalid;
    assign bus0.axi_rdata = rdata0;
    assign bus1.axi_rdata = rdata1;
    assign bus0.axi_rid   = 8'h00;
    assign bus1.axi_rid   = 8'h80;
    assign bus0.axi_rresp = 2'b00;
    assign bus1.axi_rresp = 2'b00;
    assign bus0.axi_bresp = 2'b00;
    assign bus1.axi_bresp = bresp;
    assign bus0.axi_bid   = 8'h00;
    assign bus1.axi_bid   = 8'h80;

    assign arvalid = {bus1.axi_arvalid, bus0.axi_arvalid};
    assign rready  = {bus1.axi_rready,  bus0.axi_rready};
    assign awvalid = {bus1.axi_awvalid, bus0.axi_awvalid};
    assign wvalid  = {bus1.axi_wvalid,  bus0.axi_wvalid};
    assign wlast   = {bus1.axi_wlast,   1'b0};
    assign bready  = {bus1.axi_bready,  bus0.axi_bready};
    assign arlock  = {bus1.axi_arlock,  1'b0};
    assign awlock  = {bus1.axi_awlock,  1'b0};
    assign araddr0 = bus0.axi_araddr;
    assign araddr1 = bus1.axi_araddr;
    assign arlen0  = bus0.axi_arlen;
    assign arlen1  = bus1.axi_arlen;
    assign arsize  = bus1.axi_arsize;
    assign aruser  = bus1.axi_aruser;
    assign awaddr  = bus1.axi_awaddr;
    assign awlen   = bus1.axi_awlen;
    assign awsize  = bus1.axi_awsize;
    assign wdata   = bus1.axi_wdata;
    assign wstrb   = bus1.axi_wstrb;
endmodule
