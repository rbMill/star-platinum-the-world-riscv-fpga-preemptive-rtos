import axi_slave_pkg::*;

module axi_slave_top #(
    parameter AXI_ID_WIDTH = 9,
    parameter AXI_ADDR_WIDTH = 32,
    parameter AXI_DATA_WIDTH = 32,
    parameter AXI_USER_WIDTH = 36,
    parameter MAX_BURST_LENGTH = 8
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


    output  logic   [AXI_ADDR_WIDTH-1:0]    start_address,
    output  logic                  [7:0]    length,
    output  logic                  [2:0]    size,

    output  logic                           read_en,
    input   logic                           read_valid,
    output  logic                           read_ack,
    input   logic   [AXI_DATA_WIDTH-1:0]    read_data   [0:MAX_BURST_LENGTH-1],

    output  logic                           atomic,
    output  logic                  [2:0]    atomic_op,
    output  logic   [AXI_DATA_WIDTH-1:0]    atomic_data,

    output  logic                           write_en,
    input   logic                           write_done,
    output  logic                           write_ack,

    output  logic   [AXI_DATA_WIDTH-1:0]    write_data  [0:1],
    output  logic   [AXI_DATA_WIDTH/8-1:0]  write_mask
);


    axi_slave_state_t   state;
    axi_slave_state_t   next_state;

    logic   count_match;
    logic   excl_success;


    axi_slave_top   state_block  (.*);

    axi_excl_manager #(
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH)
    )   excl_manager  (.*);
    
    
    
endmodule