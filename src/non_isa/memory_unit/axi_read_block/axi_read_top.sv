import axi_read_pkg::*;

module axi_read_top #(
    parameter AXI_ID_WIDTH     = 8,
    parameter AXI_ADDR_WIDTH   = 32,
    parameter AXI_DATA_WIDTH   = 32,
    parameter AXI_USER_WIDTH   = 36,
    parameter MAX_BURST_LENGTH = 2,

    parameter AXI_ID = 0
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,

    input   logic   [AXI_ADDR_WIDTH-1:0]    start_address,
    input   logic                  [7:0]    length,
    input   logic                  [2:0]    size,

    input   logic                           read_enable,
    output  logic                           read_ready,

    input   logic                           atomic,
    input   logic                  [3:0]    atomic_op,
    input   logic   [AXI_DATA_WIDTH-1:0]    atomic_data,

    output  logic   [  AXI_ID_WIDTH-1:0]    axi_arid,
    output  logic   [AXI_ADDR_WIDTH-1:0]    axi_araddr,
    output  logic                  [7:0]    axi_arlen,
    output  logic                  [2:0]    axi_arsize,
    output  logic                  [1:0]    axi_arburst,
    output  logic                           axi_arlock,
    output  logic                  [2:0]    axi_arprot,
    output  logic   [AXI_USER_WIDTH-1:0]    axi_aruser,
    output  logic                           axi_arvalid,
    input   logic                           axi_arready,

    input   logic   [  AXI_ID_WIDTH-1:0]    axi_rid,
    input   logic   [AXI_DATA_WIDTH-1:0]    axi_rdata,
    input   logic                  [1:0]    axi_rresp,
    input   logic                           axi_rlast,
    input   logic                           axi_rvalid,
    output  logic                           axi_rready,

    output  logic                           read_error,
    output  logic   [AXI_ADDR_WIDTH-1:0]    read_addr,
    output  logic                           read_valid,
    input   logic                           read_ack,
    output  logic   [AXI_DATA_WIDTH-1:0]    read_data   [0:MAX_BURST_LENGTH-1]
);

    axi_read_master_state_t state;
    axi_read_master_state_t next_state;

    logic [7:0] count;
    logic [7:0] count_ref;
    logic count_match;
    logic count_reset;
    logic count_increment;


    axi_read_state  state_block     (.*);

    axi_read_status #(
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH)
    ) status_block (.*);

    axi_burst_cntr  burst_cntr      (.*, .next_count(), .next_count_match ());

    axi_read_addr_ch #(
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH),
        .AXI_USER_WIDTH (AXI_USER_WIDTH),
        .AXI_ID         (AXI_ID)
    ) addr_channel (.*);

    axi_read_data_ch #(
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH),
        .MAX_BURST_LENGTH(MAX_BURST_LENGTH),
        .AXI_ID         (AXI_ID)
    ) data_channel (.*);


    always_ff @( posedge axi_clock ) begin : count_ref_update
        if (~axi_reset_n)
            count_ref <= 8'b0;
        else if (next_state == READ_ADDR)
            count_ref <= length;
    end


    always_comb begin : count_reset_increment_set
        count_reset = (next_state == READ_ADDR);
        count_increment = (axi_rvalid & (state == READ_DATA));
    end

    
endmodule