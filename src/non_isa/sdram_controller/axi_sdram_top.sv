module axi_sdram_top #(
    parameter AXI_ID_WIDTH = 9,
    parameter AXI_ADDR_WIDTH = 32,
    parameter AXI_DATA_WIDTH = 32,
    parameter AXI_USER_WIDTH = 36,
    parameter MAX_BURST_LENGTH = 8,

    parameter ROW_WIDTH     = 13,
    parameter COL_WIDTH     = 9,
    parameter DATA_WIDTH    = 32,
    parameter BANK_WIDTH    = 2,
    parameter MASK_WIDTH    = 4,

    parameter CAS_LENGTH    = 3,
    parameter tINIT_US      = 100,
    parameter tWR_NS        = 15,
    parameter tRP_NS        = 18,
    parameter tRC_NS        = 60,
    parameter tRCD_NS       = 18,
    parameter tRFC_NS       = 80,
    parameter tXSR_NS       = 80,
    parameter tRAS_NS       = 42,
    parameter tREF_MS       = 64,
    parameter tMRD_CLK      = 2,

    parameter [63:0] CLK_FREQ   = 100_000_000
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,

    input   logic   [  AXI_ID_WIDTH-1:0]    axi_arid,
    input   logic   [AXI_ADDR_WIDTH-1:0]    axi_araddr,
    input   logic                  [7:0]    axi_arlen,
    input   logic                  [2:0]    axi_arsize,
    input   logic                  [1:0]    axi_arburst,
    input   logic                           axi_arlock,
    input   logic                  [2:0]    axi_arprot,
    input   logic   [AXI_USER_WIDTH-1:0]    axi_aruser,
    input   logic                           axi_arvalid,
    output  logic                           axi_arready,

    output  logic   [  AXI_ID_WIDTH-1:0]    axi_rid,
    output  logic   [AXI_DATA_WIDTH-1:0]    axi_rdata,
    output  logic                  [1:0]    axi_rresp,
    output  logic                           axi_rlast,
    output  logic                           axi_rvalid,
    input   logic                           axi_rready,

    input   logic   [  AXI_ID_WIDTH-1:0]    axi_awid,
    input   logic   [AXI_ADDR_WIDTH-1:0]    axi_awaddr,
    input   logic                  [7:0]    axi_awlen,
    input   logic                  [2:0]    axi_awsize,
    input   logic                  [1:0]    axi_awburst,
    input   logic                           axi_awlock,
    input   logic                  [2:0]    axi_awprot,
    input   logic                           axi_awvalid,
    output  logic                           axi_awready,

    input   logic   [AXI_DATA_WIDTH-1:0]    axi_wdata,
    input   logic   [AXI_DATA_WIDTH/8-1:0]  axi_wstrb,
    input   logic                           axi_wlast,
    input   logic                           axi_wvalid,
    output  logic                           axi_wready,

    output  logic   [  AXI_ID_WIDTH-1:0]    axi_bid,
    output  logic                  [1:0]    axi_bresp,
    output  logic                           axi_bvalid,
    input   logic                           axi_bready,

    output  logic   [DATA_WIDTH-1:0]    data_out,
    output  logic                       data_en,    

    // SDRAM side
    output  logic                       SDRAM_CLK,
    output  logic                       SDRAM_CKE,
    input   logic   [DATA_WIDTH-1:0]    SDRAM_DQ,
    output  logic   [MASK_WIDTH-1:0]    SDRAM_DQM,
    output  logic   [ ROW_WIDTH-1:0]    SDRAM_ADDR,
    output  logic   [BANK_WIDTH-1:0]    SDRAM_BA,
    output  logic                       SDRAM_CS_N,
    output  logic                       SDRAM_WE_N,
    output  logic                       SDRAM_CAS_N,
    output  logic                       SDRAM_RAS_N
);

    logic atomic;
    logic [2:0] atomic_op;
    logic [AXI_DATA_WIDTH-1:0]  atomic_data;

    logic read_valid;
    logic read_valid_sdram;

    logic write_ready;
    logic write_ready_sdram;

    logic read_enable;
    logic read_enable_sdram;

    logic write_enable;
    logic write_enable_sdram;

    logic [AXI_ADDR_WIDTH-1:0]  start_address;
    logic [AXI_ADDR_WIDTH-1:0]  address_sdram;

    logic [AXI_DATA_WIDTH-1:0]  write_data;
    logic [AXI_DATA_WIDTH-1:0]  write_data_sdram;
    
    logic [MASK_WIDTH-1:0]  write_mask;
    logic [MASK_WIDTH-1:0]  write_mask_sdram;

    logic [AXI_DATA_WIDTH-1:0]  read_data [0:MAX_BURST_LENGTH-1];

    

    axi_slave_top #(
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH),
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH),
        .AXI_USER_WIDTH (AXI_USER_WIDTH),
        .MAX_BURST_LENGTH (MAX_BURST_LENGTH)
    ) axi (.*);

    axi_sdram_bridge #(
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH),
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH),
        .MAX_BURST_LENGTH (MAX_BURST_LENGTH)
    ) bridge (.*);

    sdram_top #(
        .ROW_WIDTH      (ROW_WIDTH),
        .COL_WIDTH      (COL_WIDTH),
        .DATA_WIDTH     (DATA_WIDTH),
        .BANK_WIDTH     (BANK_WIDTH),
        .MASK_WIDTH     (MASK_WIDTH),
        .CAS_LENGTH     (CAS_LENGTH),
        .BURST_LENGTH   (MAX_BURST_LENGTH),
        .tINIT_US       (tINIT_US),
        .tWR_NS         (tWR_NS),
        .tRP_NS         (tRP_NS),
        .tRC_NS         (tRC_NS),
        .tRCD_NS        (tRCD_NS),
        .tRFC_NS        (tRFC_NS),
        .tXSR_NS        (tXSR_NS),
        .tRAS_NS        (tRAS_NS),
        .tREF_MS        (tREF_MS),
        .tMRD_CLK       (tMRD_CLK),
        .CLK_FREQ       (CLK_FREQ)
    ) sdram (
        .*,
        .clock      (axi_clock),
        .reset_n    (axi_reset_n),
        .address    (address_sdram[25:0]),
        .write_data (write_data_sdram),
        .write_mask (write_mask_sdram),
        .write_en   (write_enable_sdram),
        .read_en    (read_enable_sdram),
        .r_valid    (read_valid_sdram),
        .r_ack      (read_valid_sdram),
        .write_ready(write_ready_sdram)
    );
    
endmodule