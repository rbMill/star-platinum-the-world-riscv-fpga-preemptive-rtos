import axi_write_pkg::*;

module axi_write_top (
    axi_if.master   bus,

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
    

    axi_write_fsm   fsm     (.*);
    axi_write_comb  comb    (
        .*,
        .axi_awready    (bus.m_axi_awready),
        .axi_wready     (bus.m_axi_wready),
        .axi_bid        (bus.m_axi_bid),
        .axi_bresp      (bus.m_axi_bresp),
        .axi_buser      (bus.m_axi_buser),
        .axi_bvalid     (bus.m_axi_bvalid),
        .axi_bready     (bus.m_axi_bready)
    );
    
endmodule