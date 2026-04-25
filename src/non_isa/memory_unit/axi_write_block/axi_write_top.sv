import axi_write_pkg::*;

module axi_write_top #(
    parameter AXI_ID_WIDTH = 8,
    parameter AXI_ADDR_WIDTH = 32,
    parameter AXI_DATA_WIDTH = 32,
    parameter MAX_BURST_LENGTH = 2,

    parameter AXI_ID = 0
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,

    input   logic   [AXI_ADDR_WIDTH-1:0]    start_address,
    input   logic                  [7:0]    length,
    input   logic                  [2:0]    size,

    input   logic                           store_enable,
    input   logic   [AXI_DATA_WIDTH-1:0]    store_data  [0:MAX_BURST_LENGTH-1],
    input   logic   [AXI_DATA_WIDTH/8-1:0]  store_mask,

    output  logic                           store_done,
    input   logic                           store_ack,

    output  logic                           atomic,
    output  logic                           atomic_fail,

    output  logic   [  AXI_ID_WIDTH-1:0]    axi_awid,
    output  logic   [AXI_ADDR_WIDTH-1:0]    axi_awaddr,
    output  logic                  [7:0]    axi_awlen,
    output  logic                  [2:0]    axi_awsize,
    output  logic                  [1:0]    axi_awburst,
    output  logic                           axi_awlock,
    output  logic                  [2:0]    axi_awprot,
    output  logic                           axi_awvalid,
    input   logic                           axi_awready,

    output  logic   [AXI_DATA_WIDTH-1:0]    axi_wdata,
    output  logic   [AXI_DATA_WIDTH/8-1:0]  axi_wstrb,
    output  logic                           axi_wlast,
    output  logic                           axi_wvalid,
    input   logic                           axi_wready,

    input   logic   [  AXI_ID_WIDTH-1:0]    axi_bid,
    input   logic                  [1:0]    axi_bresp,
    input   logic                           axi_bvalid,
    output  logic                           axi_bready
);


    axi_write_master_state_t    state;
    axi_write_master_state_t    next_state;

    logic [7:0] count_ref;
    logic [7:0] next_count;
    logic [7:0] count;
    logic count_reset;
    logic count_match;
    logic next_count_match;
    logic count_increment;

    axi_write_state     state_block     (.*);
    axi_write_status    status_block    (.*);
    axi_burst_cntr      burst_cntr      (.*);


    axi_write_addr_ch #(
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH),
        .AXI_ID         (AXI_ID)
    ) addr_channel (.*);


    axi_write_data_ch #(
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH),
        .MAX_BURST_LENGTH(MAX_BURST_LENGTH)
    ) data_channel (.*);


    always_ff @( posedge axi_clock ) begin : count_ref_update
        if (~axi_reset_n)
            count_ref <= 8'b0;
        else if (next_state == WRITE_ADDR)
            count_ref <= length;
    end


    always_comb begin : count_reset_increment_set
        count_reset = (next_state == WRITE_ADDR);
        count_increment = (axi_wvalid & (state == WRITE_DATA));
    end


endmodule