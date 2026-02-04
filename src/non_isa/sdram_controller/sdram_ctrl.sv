
module sdram_ctrl import sdram_ctrl_pkg::*; #(
    parameter CAS_LATENCY = 3,
    parameter RD_BURST_LENGTH = 8,

    parameter AXI_ID_WIDTH = 8,
    parameter AXI_ADDR_WIDTH = 32,
    parameter AXI_DATA_WIDTH = 32
) (

    output          sdram_clk,
    output          sdram_cke,
    output  [ 1:0]  sdram_ba,
    output  [12:0]  sdram_addr,
    inout   [31:0]  sdram_dq,
    output  [ 3:0]  sdram_dqm,
    output          sdram_cas_n,
    output          sdram_ras_n,
    output          sdram_we_n,
    output          sdram_cs_n,


    input   logic   clk,
    input   logic   reset_n,

    input   logic   [AXI_ID_WIDTH-1:0]      s_axi_awid,
    input   logic   [AXI_ADDR_WIDTH-1:0]    s_axi_awaddr,
    input   logic   [1:0]                   s_axi_awburst,
    input   logic   [7:0]                   s_axi_awlen,
    input   logic   [2:0]                   s_axi_awsize,
    input   logic                           s_axi_awlock,
    input   logic   [2:0]                   s_axi_awprot,
    input   logic                           s_axi_awvalid,
    output  logic                           s_axi_awready,

    input   logic   [AXI_DATA_WIDTH-1:0]    s_axi_wdata,
    input   logic   [AXI_DATA_WIDTH/8-1:0]      s_axi_wstrb,
    input   logic                           s_axi_wlast,
    input   logic                           s_axi_wvalid,
    output  logic                           s_axi_wready,

    output  logic   [AXI_ID_WIDTH-1:0]      s_axi_bid,
    output  logic   [1:0]                   s_axi_bresp,
    output  logic                           s_axi_bvalid,
    input   logic                           s_axi_bready,

    input   logic   [AXI_ID_WIDTH-1:0]      s_axi_arid,
    input   logic   [AXI_ADDR_WIDTH-1:0]    s_axi_araddr,
    input   logic   [1:0]                   s_axi_arburst,
    input   logic   [7:0]                   s_axi_arlen,
    input   logic   [2:0]                   s_axi_arsize,
    input   logic                           s_axi_arlock,
    input   logic   [2:0]                   s_axi_arprot,
    input   logic                           s_axi_arvalid,
    output  logic                           s_axi_arready,

    output  logic   [AXI_ID_WIDTH-1:0]      s_axi_rid,
    output  logic   [AXI_DATA_WIDTH-1:0]    s_axi_rdata,
    output  logic                           s_axi_rlast,
    output  logic   [1:0]                   s_axi_rresp,
    output  logic                           s_axi_rvalid,
    input   logic                           s_axi_rready
);

    logic   [AXI_DATA_WIDTH-1:0]  read_buffer [0:RD_BURST_LENGTH-1];

    sdram_main_state_t state;
    sdram_main_state_t next_state;

    logic   [ 2:0]  substate;
    logic   [ 2:0]  next_substate;

    logic   [13:0]  count;
    logic   [13:0]  next_count;

    logic   [ 7:0]  burst_cntr;
    logic   [ 7:0]  next_burst_cntr;

    logic   [ 9:0]  refresh_cntr;
    logic   [ 9:0]  next_refresh_cntr;

    logic   [31:0]  addr_buffer;
    logic   [31:0]  dq_buffer;
    logic           next_drive_dq;
    logic   [31:0]  next_addr_buffer;

    logic   [AXI_ID_WIDTH-1:0]  wr_id_buffer;
    logic   [AXI_ID_WIDTH-1:0]  next_wr_id;
    logic   [AXI_ID_WIDTH-1:0]  rd_id_buffer;
    logic   [AXI_ID_WIDTH-1:0]  next_rd_id;

    logic           next_wr_buffer;

    logic   [31:0]  next_dq;
    logic   [ 3:0]  next_dqm;

    logic   [ 1:0]  next_ba;
    logic   [12:0]  next_addr;

    logic   next_we_n;
    logic   next_cas_n;
    logic   next_ras_n;
    logic   next_cs_n;

    logic   next_awready;
    logic   next_wready;
    logic   next_arready;
    logic   next_rlast;
    logic   next_rvalid;

    logic   [AXI_ID_WIDTH-1:0]      next_bid;
    logic                           next_bvalid;
    logic   [AXI_DATA_WIDTH-1:0]    next_rdata;


    // Use the AXI clock as SDRAM clock
    assign sdram_clk = clk;


    sdram_ctrl_fsm  #(
        .RD_BURST_LENGTH(RD_BURST_LENGTH),
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH),
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH)
    ) fsm (.*);

    sdram_ctrl_comb #(
        .CAS_LATENCY        (CAS_LATENCY),
        .RD_BURST_LENGTH    (RD_BURST_LENGTH),
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH),
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH)
    ) comb (
        .*,
        .sdram_dq   (dq_buffer)
    );

    
endmodule