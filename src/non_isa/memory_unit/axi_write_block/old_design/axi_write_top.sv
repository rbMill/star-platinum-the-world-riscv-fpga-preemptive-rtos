
module axi_write_top import axi_write_pkg::*; #(
    parameter logic [7:0]   AXI_ID = 8'b0
) (
    axi_if  bus,

    input   logic           axi_wr_valid,
    input   logic   [ 1:0]  axi_wr_size,
    input   logic   [31:0]  axi_wr_addr,
    input   logic   [31:0]  axi_wr_data,
    output  logic           axi_wr_done
);

    axi_write_state_t state;
    axi_write_state_t next_state;

    logic   [31:0]  next_axi_awaddr;
    logic           next_axi_awvalid;
    logic   [31:0]  next_axi_wdata;
    logic   [ 3:0]  next_axi_wstrb;
    logic           next_axi_wvalid;
    logic           next_axi_bready;
    logic           next_axi_wr_done;
    

    axi_write_fsm #(AXI_ID) fsm (.*);

    axi_write_comb  comb    (
        .*,
        .axi_awready    (bus.axi_awready),
        .axi_wready     (bus.axi_wready),
        .axi_bid        (bus.axi_bid),
        .axi_bresp      (bus.axi_bresp),
        .axi_buser      (bus.axi_buser),
        .axi_bvalid     (bus.axi_bvalid),
        .axi_bready     (bus.axi_bready)
    );

    
endmodule