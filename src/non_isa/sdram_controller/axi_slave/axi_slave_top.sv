import axi_slave_pkg::*;

module axi_slave_top #(
    parameter AXI_ID_WIDTH = 9,
    parameter AXI_ADDR_WIDTH = 26,
    parameter AXI_DATA_WIDTH = 32,
    parameter AXI_USER_WIDTH = 37,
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
    // output  logic                  [7:0]    length,
    // output  logic                  [2:0]    size,

    output  logic                           read_enable,
    input   logic                           read_valid,
    // output  logic                           read_ack,
    input   logic   [AXI_DATA_WIDTH-1:0]    read_data   [0:MAX_BURST_LENGTH-1],

    output  logic                           atomic,
    output  logic                  [3:0]    atomic_op,
    output  logic   [AXI_DATA_WIDTH-1:0]    atomic_data,

    output  logic                           write_enable,
    input   logic                           write_ready,

    output  logic   [AXI_DATA_WIDTH-1:0]    write_data,
    output  logic   [AXI_DATA_WIDTH/8-1:0]  write_mask
);


    axi_slave_state_t   state;
    axi_slave_state_t   next_state;

    logic   addr_match;
    logic   next_addr_match;
    logic   excl_success;
    logic   excl_fail;

    // logic   count_reset;
    logic   addr_increment;
    logic   read_increment;
    logic   write_increment;
    logic   [7:0]   addr_count;
    logic   [2:0]   index;
    // logic   [7:0]   count_ref;

    // logic   [AXI_ADDR_WIDTH-1:0]    read_start_addr;
    // logic   [AXI_ADDR_WIDTH-1:0]    write_start_addr;
    // logic                  [7:0]    read_length;
    // logic                  [7:0]    write_length;


    axi_slave_state   state_block  (.*);

    axi_excl_manager #(
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH)
    )   excl_manager  (.*);

    axi_slave_addr_cntr #(
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH)
    ) addr_cntr (.*, .addr_count (start_address));

    axi_slave_raddr_ch  #(
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH)
    ) raddr_ch (.*);

    axi_slave_rdata_ch #(
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH)
    ) rdata_ch (.*);

    axi_slave_waddr_ch waddr_ch (.*);

    axi_slave_wdata_ch #(
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH)
    ) wdata_ch (.*);

    axi_slave_wresp_ch #(
        .AXI_ID_WIDTH   (AXI_ID_WIDTH)
    ) wresp_ch (.*);
    

    // always_ff @( posedge axi_clock ) begin : count_ref_update
    //     if (~axi_reset_n)
    //         count_ref <= 8'b0;
    //     else if (next_state == READ_ADDR)
    //         count_ref <= axi_arlen;
    //     else if (next_state == WRITE_ADDR)
    //         count_ref <= axi_awlen;
    // end


    always_ff @( posedge axi_clock ) begin : write_increment_update
        if (~axi_reset_n)
            write_increment <= 1'b0;
        else
            write_increment <= axi_wvalid & axi_wready & (state == WRITE_DATA);
    end


    always_comb begin : count_reset_increment_set
        read_increment = axi_rvalid & axi_rready & (state == READ_DATA);
        addr_increment = read_increment | write_increment;
        
        // start_address = (state inside {READ_ADDR, READ_DATA}) ? read_start_addr : write_start_addr;
        // length = (state inside {READ_ADDR, READ_DATA}) ? read_length : write_length;
    end
    
    
endmodule